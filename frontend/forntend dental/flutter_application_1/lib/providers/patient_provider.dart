import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';

import '../services/patient_service.dart';
import '../providers/auth_provider.dart';

final patientServiceProvider = Provider<PatientService>(
  (ref) => PatientService(),
);

final patientsProvider =
    StateNotifierProvider<PatientsNotifier, AsyncValue<List<dynamic>>>(
      (ref) => PatientsNotifier(ref),
    );

class PatientsNotifier extends StateNotifier<AsyncValue<List<dynamic>>> {
  PatientsNotifier(this._ref) : super(const AsyncValue.loading()) {
    fetch();
  }

  final Ref _ref;

  Future<void> fetch({int page = 1}) async {
    state = const AsyncValue.loading();
    try {
      final ps = _ref.read(patientServiceProvider);
      final resp = await ps.getPatients(page: page);
      if (resp.statusCode == 200) {
        final payload = resp.data;
        final data = payload is Map<String, dynamic>
            ? (payload['patients'] as List? ?? [])
            : (payload as List? ?? []);
        state = AsyncValue.data(data);
      } else {
        state = AsyncValue.error('Failed to load patients', StackTrace.current);
      }
    } on DioException catch (e) {
      final payload = e.response?.data;
      String message;

      // Extract readable message from common payload shapes
      if (payload == null) {
        message = e.message ?? 'Network error';
      } else if (payload is String) {
        message = payload;
      } else if (payload is Map) {
        if (payload.containsKey('message')) {
          message = payload['message'].toString();
        } else if (payload.containsKey('errors')) {
          final errs = payload['errors'];
          if (errs is Map) {
            message = errs.values
                .map((v) => (v is List) ? v.join(', ') : v.toString())
                .join(', ');
          } else if (errs is List) {
            message = errs.join(', ');
          } else {
            message = errs.toString();
          }
        } else {
          message = payload.toString();
        }
      } else {
        message = payload.toString();
      }

      // If unauthorized, proactively clear session and surface friendly message
      if (e.response?.statusCode == 401) {
        // Schedule logout non-blockingly to avoid reentrancy/blocking inside the provider
        Future.microtask(() async {
          try {
            await _ref.read(authNotifierProvider.notifier).logout();
          } catch (_) {
            // ignore any logout errors
          }
        });
        state = AsyncValue.error(
          'Session expired. Please sign in again.',
          StackTrace.current,
        );
        return;
      }

      state = AsyncValue.error(message, StackTrace.current);
    } catch (e) {
      state = AsyncValue.error(e.toString(), StackTrace.current);
    }
  }

  Future<void> createPatient(Map<String, dynamic> data) async {
    try {
      final ps = _ref.read(patientServiceProvider);
      await ps.createPatient(data);
      await fetch();
    } on DioException catch (e) {
      throw Exception(_extractErrorMessage(e));
    }
  }

  Future<void> updatePatient(String id, Map<String, dynamic> data) async {
    try {
      final ps = _ref.read(patientServiceProvider);
      await ps.updatePatient(id, data);
      await fetch();
    } on DioException catch (e) {
      throw Exception(_extractErrorMessage(e));
    }
  }

  Future<void> deletePatient(String id) async {
    try {
      final ps = _ref.read(patientServiceProvider);
      await ps.deletePatient(id);
      final current = state.valueOrNull ?? [];
      state = AsyncValue.data(
        current.where((p) => (p as Map?)?['_id']?.toString() != id).toList(),
      );
    } on DioException catch (e) {
      throw Exception(_extractErrorMessage(e));
    }
  }

  String _extractErrorMessage(DioException e) {
    final payload = e.response?.data;
    if (payload == null) return e.message ?? 'Network error';
    if (payload is String) return payload;
    if (payload is Map && payload.containsKey('message')) {
      return payload['message'].toString();
    }
    return payload.toString();
  }
}
