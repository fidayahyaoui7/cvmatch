import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../models/cv_skill.dart';
import '../models/history_item.dart';
import '../models/match_result.dart';
import '../models/stats.dart';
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
  Stats stats = Stats.empty;
  bool refreshing = false, offline = false;
  int tab = 0; // 0 accueil, 1 analyser, 2 historique, 3 profil
  ThemeMode themeMode = ThemeMode.system;
  String? _importedText, _importedTitle;

  bool _disposed = false;

  Future<void> init() async {
    await api.init();
    final saved = api.readSetting('theme');
    themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == saved,
      orElse: () => ThemeMode.system,
    );
    _notify();
    await refresh();
  }

  void goTo(int index) {
    tab = index;
    _notify();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    _notify();
    await api.saveSetting('theme', mode.name);
  }

  /// Recharge le tableau de bord sans bloquer l'ecran. Restaure aussi le dernier CV.
  Future<void> refresh() async {
    refreshing = true;
    _notify();
    try {
      stats = Stats.fromJson(await api.stats());
      history = (await api.history())
          .map((e) => HistoryItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      if (cvId == null) {
        final cvs = await api.cvs();
        if (cvs.isNotEmpty) _setCv(Map<String, dynamic>.from(cvs.first));
      }
      offline = false;
    } catch (_) {
      offline = true;
    }
    refreshing = false;
    _notify();
  }

  void _setCv(Map<String, dynamic> data) {
    cvId = data['cv_id'] ?? data['id'];
    fileName = data['filename'] ?? fileName;
    cvSkills = (data['skills'] as List)
        .map((s) => CvSkill.fromJson(Map<String, dynamic>.from(s)))
        .toList();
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
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (file == null) return; // l'utilisateur a annule
    int size = 0;
    try {
      size = await file.length() ?? 0;
    } catch (_) {}
    if (size > 5 * 1024 * 1024) {
      error = 'PDF trop volumineux (5 Mo max).';
      _notify();
      return;
    }
    _start('Lecture du CV...');
    try {
      final data = await api.uploadCv(file);
      fileName = file.name;
      cvDegraded = data['degraded'] == true;
      _setCv(data);
      result = null;
      advice = [];
    } catch (e) {
      error = _msg(e);
    }
    _stop();
  }

  // ---------- US2 : corriger les competences detectees ----------
  Future<void> removeSkill(String name) => _saveSkills(
    cvSkills.where((s) => s.name != name).map((s) => s.name).toList(),
  );

  Future<void> addSkill(String name) {
    final n = name.trim();
    if (n.isEmpty || cvSkills.any((s) => s.name == n.toLowerCase())) {
      return Future.value();
    }
    return _saveSkills([...cvSkills.map((s) => s.name), n]);
  }

  Future<void> _saveSkills(List<String> names) async {
    if (cvId == null || loading) return;
    _start('Mise à jour...');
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
      _importedText = offerController.text.trim();
      _importedTitle = data['title'];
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
      error = "Collez le texte complet de l'offre (40 caractères minimum).";
      _notify();
      return false;
    }
    _start('Analyse de votre profil...');
    // Le titre importe ne vaut que pour le texte importe, pas pour une offre recollee.
    final title = offer == _importedText ? (_importedTitle ?? '') : '';
    try {
      result = MatchResult.fromJson(
        await api.match(cvId!, offer, title: title),
      );
    } catch (e) {
      error = _msg(e);
      _stop();
      return false;
    }
    offerTitle = result!.offerTitle.isNotEmpty
        ? result!.offerTitle
        : offer.split('\n').first;
    loadingLabel = 'Préparation des conseils...';
    _notify();
    try {
      final a = await api.advice(cvId!, offer);
      advice = ((a['advice'] ?? []) as List)
          .map((e) => AdviceItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      advice = []; // le score reste affiche meme si les conseils echouent
    }
    _stop();
    refresh();
    return true;
  }

  // ---------- US7 : historique ----------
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
    // retrait immediat (exige par le geste de balayage), puis confirmation du serveur
    history = history.where((h) => h.id != item.id).toList();
    _notify();
    try {
      await api.deleteHistory(item.id);
    } catch (e) {
      error = _msg(e);
    }
    await refresh();
  }

  // ---------- US8 : rapport PDF ----------
  /// Retourne le message a afficher, ou null si l'utilisateur a annule.
  Future<String?> exportReport() async {
    final id = result?.analysisId;
    if (id == null) return "Ce résultat n'a pas de rapport.";
    try {
      final bytes = await api.report(id);
      final saved = await FilePicker.saveFile(
        fileName: 'rapport-cvmatch.pdf',
        bytes: bytes,
        mimeType: 'application/pdf',
      );
      return saved == null ? null : 'Rapport PDF enregistré';
    } catch (e) {
      return _msg(e);
    }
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
      stats = Stats.empty;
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
        return "Serveur injoignable : vérifiez que l'API tourne et l'adresse dans Profil.";
      }
      final code = e.response?.statusCode;
      final data = e.response?.data;
      final detail = (data is Map && data['detail'] is String)
          ? data['detail']
          : null;
      if (code == 413) return 'PDF trop volumineux (5 Mo max).';
      if (code == 429) return 'Trop de requêtes, réessayez dans une minute.';
      if (detail != null) return detail;
      if (code == 400 || code == 422) return 'Fichier refusé ou illisible.';
    }
    return 'Une erreur est survenue. Réessayez.';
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
