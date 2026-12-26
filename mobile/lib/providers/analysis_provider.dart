import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../services/api_service.dart';

class AnalysisProvider extends ChangeNotifier {
  final _api = ApiService();
  bool loading = false;
  String? error, cvId, fileName;
  List<String> cvSkills = [];

  Future<void> pickCv() async {
    final r = await FilePicker.platform
        .pickFiles(type: FileType.custom, allowedExtensions: ['pdf']);
    if (r == null) return; // l'utilisateur a annulé
    _start();
    try {
      final data = await _api.uploadCv(r.files.single);
      cvId = data['cv_id'];
      fileName = r.files.single.name;
      cvSkills =
          (data['skills'] as List).map((s) => s['name'] as String).toList();
    } catch (e) {
      error = "Echec de l'import : $e";
    }
    _stop();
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