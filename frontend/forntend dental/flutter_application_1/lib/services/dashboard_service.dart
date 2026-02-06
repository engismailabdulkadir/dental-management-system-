import 'package:dio/dio.dart';

import '../core/api_client.dart';
import '../models/user.dart';

class DashboardMetrics {
  const DashboardMetrics({
    required this.patientCount,
    required this.activeAppointments,
    required this.completedAppointments,
  });

  final int patientCount;
  final int activeAppointments;
  final int completedAppointments;
}

class DashboardService {
  DashboardService({Dio? dio}) : _dio = dio ?? ApiClient().client;

  final Dio _dio;

  Future<DashboardMetrics> loadMetrics(UserRole? role) async {
    if (role == UserRole.admin) return _loadAdminMetrics();
    if (role == UserRole.dentist) return _loadDentistMetrics();

    return const DashboardMetrics(
      patientCount: 0,
      activeAppointments: 0,
      completedAppointments: 0,
    );
  }

  Future<DashboardMetrics> _loadAdminMetrics() async {
    final resp = await _dio.get('/admin/dashboard');
    final data = resp.data is Map<String, dynamic>
        ? resp.data as Map<String, dynamic>
        : <String, dynamic>{};

    final stats = (data['stats'] as Map?) ?? const {};
    final users = (stats['users'] as Map?) ?? const {};
    final appts = (stats['appointments'] as Map?) ?? const {};

    final patients = _toInt(users['totalPatients']);
    final pending = _toInt(appts['pendingAppointments']);
    final approved = _toInt(appts['approvedAppointments']);
    final completed = _toInt(appts['completedAppointments']);

    return DashboardMetrics(
      patientCount: patients,
      activeAppointments: pending + approved,
      completedAppointments: completed,
    );
  }

  Future<DashboardMetrics> _loadDentistMetrics() async {
    final responses = await Future.wait([
      _dio.get('/dentist/appointments'),
      _dio.get('/dentist/patients'),
    ]);

    final appointmentsPayload = responses[0].data;
    final patientsPayload = responses[1].data;

    final appointments = appointmentsPayload is Map<String, dynamic>
        ? (appointmentsPayload['appointments'] as List? ?? const [])
        : (appointmentsPayload as List? ?? const []);

    final patients = patientsPayload is Map<String, dynamic>
        ? (patientsPayload['patients'] as List? ?? const [])
        : (patientsPayload as List? ?? const []);

    final active = appointments.where((item) {
      if (item is! Map) return false;
      final status = (item['status'] ?? '').toString().toLowerCase();
      return status == 'pending' || status == 'approved';
    }).length;

    final completed = appointments.where((item) {
      if (item is! Map) return false;
      final status = (item['status'] ?? '').toString().toLowerCase();
      return status == 'completed';
    }).length;

    return DashboardMetrics(
      patientCount: patients.length,
      activeAppointments: active,
      completedAppointments: completed,
    );
  }

  int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '0') ?? 0;
  }
}
