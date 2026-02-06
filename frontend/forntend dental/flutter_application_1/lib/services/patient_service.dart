import 'package:dio/dio.dart';
import '../core/api_client.dart';

class PatientService {
  PatientService({Dio? dio}) : _dio = dio ?? ApiClient().client;

  final Dio _dio;

  Future<Response> getPatients({int page = 1, int limit = 20}) async {
    return _dio.get('/admin/patients', queryParameters: {'page': page, 'limit': limit});
  }

  Future<Response> getPatient(String id) async {
    return _dio.get('/admin/patients/$id');
  }

  Future<Response> createPatient(Map<String, dynamic> data) async {
    return _dio.post('/admin/patients', data: data);
  }

  Future<Response> updatePatient(String id, Map<String, dynamic> data) async {
    return _dio.put('/admin/patients/$id', data: data);
  }

  Future<Response> deletePatient(String id) async {
    return _dio.delete('/admin/patients/$id');
  }
}
