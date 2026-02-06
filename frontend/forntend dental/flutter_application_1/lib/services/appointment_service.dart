import 'package:dio/dio.dart';

import '../core/api_client.dart';

class AppointmentService {
  AppointmentService({Dio? dio}) : _dio = dio ?? ApiClient().client;

  final Dio _dio;

  Future<Response> getAdminAppointments() {
    return _dio.get('/admin/appointments');
  }

  Future<Response> createAdminAppointment(Map<String, dynamic> data) {
    return _dio.post('/admin/appointments', data: data);
  }

  Future<Response> getDentists() {
    return _dio.get('/admin/dentists');
  }

  Future<Response> updateAdminAppointmentStatus(String id, String status) {
    return _dio.patch('/admin/appointments/$id/status', data: {'status': status});
  }

  Future<Response> getDentistAppointments() {
    return _dio.get('/dentist/appointments');
  }

  Future<Response> getDentistPatients() {
    return _dio.get('/dentist/patients');
  }
}
