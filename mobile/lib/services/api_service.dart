import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';

/// Adresse du serveur par defaut : 10.0.2.2 = le PC, vu depuis l'emulateur Android.
/// Telephone reel : saisir l'IP du PC dans Reglages, ou lancer
/// `flutter run --dart-define=API_URL=http://192.168.x.x:8000`.
const _envUrl = String.fromEnvironment('API_URL');

/// Dans le navigateur, le serveur est sur la meme machine (localhost).
const _defaultUrl = _envUrl != ''
    ? _envUrl
    : (kIsWeb ? 'http://localhost:8000' : 'http://10.0.2.2:8000');

class ApiService {
  late final Dio _dio;
  String _deviceId = _randomId();
  SharedPreferences? _prefs;

  ApiService() {
    _dio = Dio(
      BaseOptions(
        baseUrl: _defaultUrl,
        connectTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 60),
        receiveTimeout: const Duration(seconds: 90),
      ),
    );
    // Identifiant anonyme de l'appareil : sert a retrouver son historique.
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          options.headers['X-Device-Id'] = _deviceId;
          handler.next(options);
        },
      ),
    );
  }

  static String _randomId() {
    final r = Random.secure();
    return List.generate(16, (_) => r.nextInt(16).toRadixString(16)).join();
  }

  String get baseUrl => _dio.options.baseUrl;

  /// Charge l'identifiant et l'adresse enregistres. Sans stockage, l'app marche quand meme.
  Future<void> init() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      final id = _prefs!.getString('device_id');
      if (id == null) {
        await _prefs!.setString('device_id', _deviceId);
      } else {
        _deviceId = id;
      }
      final url = _prefs!.getString('api_url');
      if (url != null && url.isNotEmpty) _dio.options.baseUrl = url;
    } catch (_) {}
  }

  Future<void> setBaseUrl(String url) async {
    var u = url.trim();
    while (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    if (u.isEmpty) u = _defaultUrl;
    _dio.options.baseUrl = u;
    try {
      await _prefs?.setString('api_url', u);
    } catch (_) {}
  }

  Future<bool> ping() async {
    try {
      final res = await _dio.get(
        '/health',
        options: Options(receiveTimeout: const Duration(seconds: 5)),
      );
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Map<String, dynamic> _map(Response res) =>
      Map<String, dynamic>.from(res.data as Map);

  Future<Map<String, dynamic>> uploadCv(PlatformFile f) async {
    final form = FormData.fromMap({
      // par les octets : fonctionne sur Android comme dans le navigateur
      'file': MultipartFile.fromBytes(
        await f.readAsBytes(),
        filename: f.name,
        contentType: DioMediaType('application', 'pdf'),
      ),
    });
    return _map(await _dio.post('/upload', data: form));
  }

  Future<List<dynamic>> updateSkills(String cvId, List<String> skills) async {
    final res = await _dio.put('/cv/$cvId/skills', data: {'skills': skills});
    return List<dynamic>.from(res.data as List);
  }

  Future<Map<String, dynamic>> offerFromUrl(String url) async =>
      _map(await _dio.post('/offer/from-url', data: {'url': url}));

  Future<Map<String, dynamic>> match(
    String cvId,
    String offer, {
    String title = '',
  }) async => _map(
    await _dio.post(
      '/match',
      data: {'cv_id': cvId, 'offer_text': offer, 'offer_title': title},
    ),
  );

  Future<Map<String, dynamic>> advice(String cvId, String offer) async => _map(
    await _dio.post('/advice', data: {'cv_id': cvId, 'offer_text': offer}),
  );

  Future<Map<String, dynamic>> stats() async => _map(await _dio.get('/stats'));

  Future<List<dynamic>> cvs() async =>
      List<dynamic>.from((await _dio.get('/cv')).data as List);

  Future<Uint8List> report(String analysisId) async {
    final res = await _dio.get<List<int>>(
      '/history/$analysisId/report.pdf',
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(res.data!);
  }

  String? readSetting(String key) => _prefs?.getString(key);

  Future<void> saveSetting(String key, String value) async {
    try {
      await _prefs?.setString(key, value);
    } catch (_) {}
  }

  Future<List<dynamic>> history() async =>
      List<dynamic>.from((await _dio.get('/history')).data as List);

  Future<Map<String, dynamic>> historyDetail(String id) async =>
      _map(await _dio.get('/history/$id'));

  Future<void> deleteHistory(String id) async {
    await _dio.delete('/history/$id');
  }

  Future<void> deleteMyData() async {
    await _dio.delete('/me');
  }
}
