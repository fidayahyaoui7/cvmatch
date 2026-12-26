import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../models/cv_skill.dart';
import '../models/history_item.dart';
import '../models/match_result.dart';
import '../services/api_service.dart';

/// Etat de l'application. Aucune logique d'IA ici : on appelle l'API et on affiche.
class AnalysisProvider extends ChangeNotifier {
  final ApiService api;
  AnalysisProvider({ApiService? api}) : api = api ?? ApiService();

  final offerController = TextEditingController();

  bool loading = false;
  String loadingLabel = '';
  String? error, cvId, fileName, offerTitle;
  bool cvDegraded = false;
  List<CvSkill> cvSkills = [];
  MatchResult? result;
  List<AdviceItem> advice = [];
  List<HistoryItem> history = [];

  bool _disposed = false;

  Future<void> init() async {
    await api.init();
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    offerController.dispose();
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  // ---------- F1 : import du CV ----------
  Future<void> pickCv() async {
    if (loading) return;
    final file = await FilePicker.pickFile(
        type: FileType.custom, allowedExtensions: ['pdf']);
    if (file == null) return; // l'utilisateur a annule
    if (file.path == null) {
      error = "Impossible de lire ce fichier. Choisissez-le depuis le stockage de l'appareil.";
      _notify();
      return;
    }
    int size = 0;
    try {
      size = await File(file.path!).length();
    } catch (_) {}
    if (size > 5 * 1024 * 1024) {
      error = 'PDF trop volumineux (5 Mo max).';
      _notify();
      return;
    }
    _start('Lecture du CV...');
    try {
      final data = await api.uploadCv(file);
      cvId = data['cv_id'];
      fileName = file.name;
      cvDegraded = data['degraded'] == true;
      cvSkills = (data['skills'] as List)
          .map((s) => CvSkill.fromJson(Map<String, dynamic>.from(s)))
          .toList();
      result = null;
      advice = [];
    } catch (e) {
      error = _msg(e);
    }
    _stop();
  }

  // ---------- US2 : corriger les competences detectees ----------
  Future<void> removeSkill(String name) =>
      _saveSkills(cvSkills.where((s) => s.name != name).map((s) => s.name).toList());

  Future<void> addSkill(String name) {
    final n = name.trim();
    if (n.isEmpty || cvSkills.any((s) => s.name == n.toLowerCase())) {
      return Future.value();
    }
    return _saveSkills([...cvSkills.map((s) => s.name), n]);
  }

  Future<void> _saveSkills(List<String> names) async {
    if (cvId == null || loading) return;
    _start('Mise a jour...');
    try {
      final data = await api.updateSkills(cvId!, names);
      cvSkills = data
          .map((s) => CvSkill.fromJson(Map<String, dynamic>.from(s)))
          .toList();
      result = null; // l'ancien score n'est plus valable
      advice = [];
    } catch (e) {
      error = _msg(e);
    }
    _stop();
  }

  // ---------- F3 : offre depuis un lien ----------
  Future<void> importOfferFromUrl(String url) async {
    if (loading) return;
    _start("Lecture de l'offre...");
    try {
      final data = await api.offerFromUrl(url.trim());
      offerController.text = data['text'] ?? '';
      offerTitle = data['title'];
    } catch (e) {
      error = _msg(e);
    }
    _stop();
  }

  // ---------- F4/F5/F6 : analyse ----------
  /// Retourne true si le resultat peut etre affiche.
  Future<bool> analyze() async {
    if (loading) return false;
    final offer = offerController.text.trim();
    if (cvId == null) {
      error = "Importez d'abord un CV";
      _notify();
      return false;
    }
    if (offer.length < 40) {
      error = "Collez le texte complet de l'offre (40 caracteres minimum).";
      _notify();
      return false;
    }
    _start('Analyse en cours...');
    try {
      result = MatchResult.fromJson(await api.match(cvId!, offer));
    } catch (e) {
      error = _msg(e);
      _stop();
      return false;
    }
    offerTitle ??= offer.split('\n').first;
    try {
      final a = await api.advice(cvId!, offer);
      advice = ((a['advice'] ?? []) as List)
          .map((e) => AdviceItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      advice = []; // le score reste affiche meme si les conseils echouent
    }
    _stop();
    return true;
  }

  // ---------- US7 : historique ----------
  Future<void> loadHistory() async {
    _start('Chargement...');
    try {
      history = (await api.history())
          .map((e) => HistoryItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      error = _msg(e);
    }
    _stop();
  }

  Future<bool> openHistory(HistoryItem item) async {
    _start('Chargement...');
    try {
      final d = await api.historyDetail(item.id);
      result = MatchResult.fromJson(Map<String, dynamic>.from(d['match']));
      offerTitle = d['offer_title'];
      advice = d['advice'] == null
          ? []
          : ((d['advice']['advice'] ?? []) as List)
              .map((e) => AdviceItem.fromJson(Map<String, dynamic>.from(e)))
              .toList();
      _stop();
      return true;
    } catch (e) {
      error = _msg(e);
      _stop();
      return false;
    }
  }

  Future<void> deleteHistoryItem(HistoryItem item) async {
    try {
      await api.deleteHistory(item.id);
      history = history.where((h) => h.id != item.id).toList();
    } catch (e) {
      error = _msg(e);
    }
    _notify();
  }

  // ---------- US9 : supprimer mes donnees ----------
  Future<bool> deleteMyData() async {
    _start('Suppression...');
    try {
      await api.deleteMyData();
      cvId = fileName = offerTitle = null;
      cvSkills = [];
      result = null;
      advice = [];
      history = [];
      offerController.clear();
      _stop();
      return true;
    } catch (e) {
      error = _msg(e);
      _stop();
      return false;
    }
  }

  void clearError() {
    error = null;
    _notify();
  }

  /// Message lisible : on montre le texte du serveur quand il est clair.
  String _msg(Object e) {
    if (e is DioException) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.receiveTimeout) {
        return "Serveur injoignable : verifiez que l'API tourne et l'adresse dans Reglages.";
      }
      final code = e.response?.statusCode;
      final data = e.response?.data;
      final detail = (data is Map && data['detail'] is String) ? data['detail'] : null;
      if (code == 413) return 'PDF trop volumineux (5 Mo max).';
      if (code == 429) return 'Trop de requetes, reessayez dans une minute.';
      if (detail != null) return detail;
      if (code == 400 || code == 422) return 'Fichier refuse ou illisible.';
    }
    return 'Une erreur est survenue. Reessayez.';
  }

  void _start(String label) {
    loading = true;
    loadingLabel = label;
    error = null;
    _notify();
  }

  void _stop() {
    loading = false;
    _notify();
  }
}
