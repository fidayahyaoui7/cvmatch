import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';

class ApiService {
  // 10.0.2.2 = le PC, vu depuis l'émulateur Android
  final Dio _dio = Dio(BaseOptions(
    baseUrl: 'http://10.0.2.2:8000',
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 90),
  ));

  Future<Map<String, dynamic>> uploadCv(PlatformFile f) async {
    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(f.path!,
          filename: f.name, contentType: DioMediaType('application', 'pdf')),
    });
    final res = await _dio.post('/upload', data: form);
    return Map<String, dynamic>.from(res.data);
  }

  Future<Map<String, dynamic>> match(String cvId, String offer) async {
    final res =
        await _dio.post('/match', data: {'cv_id': cvId, 'offer_text': offer});
    return Map<String, dynamic>.from(res.data);
  }

  Future<Map<String, dynamic>> advice(String cvId, String offer) async {
    final res =
        await _dio.post('/advice', data: {'cv_id': cvId, 'offer_text': offer});
    return Map<String, dynamic>.from(res.data);
  }
}