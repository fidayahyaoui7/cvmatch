import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../services/api_service.dart';
import '../models/match_result.dart';

class AnalysisProvider extends ChangeNotifier {
  final _api = ApiService();
  bool loading = false;
  String? error, cvId, fileName;
  List<String> cvSkills = [];
  MatchResult? result;
  List<Map<String, dynamic>> advice = [];

  Future<void> pickCv() async {
    final file = await FilePicker.pickFile(
        type: FileType.custom, allowedExtensions: ['pdf']);
    if (file == null) return; // l'utilisateur a annulé
    _start();
    try {
      final data = await _api.uploadCv(file);
      cvId = data['cv_id'];
      fileName = file.name;
      cvSkills =
          (data['skills'] as List).map((s) => s['name'] as String).toList();
    } catch (e) {
      error = _msg(e);
    }
    _stop();
  }

  Future<void> analyze(String offer) async {
    if (cvId == null) {
      error = "Importez d'abord un CV";
      notifyListeners();
      return;
    }
    _start();
    try {
      result = MatchResult.fromJson(await _api.match(cvId!, offer));
    } catch (e) {
      error = _msg(e);
      _stop();
      return;
    }
    try {
      final a = await _api.advice(cvId!, offer);
      advice = List<Map<String, dynamic>>.from(a['advice']);
    } catch (_) {
      advice = []; // le score reste affiché même si les conseils échouent
    }
    _stop();
  }

  String _msg(Object e) {
    if (e is DioException) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.connectionError) {
        return "Serveur injoignable : verifiez que l'API tourne.";
      }
      final code = e.response?.statusCode;
      if (code == 400 || code == 422) return 'PDF refuse ou illisible.';
      if (code == 413) return 'PDF trop volumineux (5 Mo max).';
    }
    return 'Erreur : $e';
  }

  void _start() {
    loading = true;
    error = null;
    notifyListeners();
  }

  void _stop() {
    loading = false;
    notifyListeners();
  }
}