import 'package:dio/dio.dart';

import '../core/api_client.dart';

class PaymentService {
  PaymentService({Dio? dio}) : _dio = dio ?? ApiClient().client;

  final Dio _dio;

  Future<Response> getMyPayments() {
    return _dio.get('/payments/my');
  }

  Future<Response> getAllPayments() {
    return _dio.get('/payments');
  }

  Future<Response> makePayment(
    String appointmentId, {
    String method = 'cash',
    String status = 'paid',
    double? amount,
  }) {
    return _dio.post('/payments', data: {
      'appointmentId': appointmentId,
      'method': method,
      'status': status,
      if (amount != null) 'amount': amount,
    });
  }

  Future<Response> getMyAppointments() {
    return _dio.get('/appointments/my');
  }
}
