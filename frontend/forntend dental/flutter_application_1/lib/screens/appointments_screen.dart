import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user.dart';
import '../providers/auth_provider.dart';
import '../services/appointment_service.dart';

final appointmentServiceProvider = Provider<AppointmentService>((ref) {
  return AppointmentService();
});

class AppointmentsScreen extends ConsumerStatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  ConsumerState<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends ConsumerState<AppointmentsScreen> {
  bool _loading = true;
  bool _updating = false;
  String? _error;
  List<dynamic> _appointments = const [];
  List<dynamic> _dentistPatients = const [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final auth = ref.read(authNotifierProvider).valueOrNull;
    final role = auth?.user?.role;
    final service = ref.read(appointmentServiceProvider);

    try {
      if (role == UserRole.admin) {
        final resp = await service.getAdminAppointments();
        setState(() {
          _appointments = _extractList(resp.data, 'appointments');
          _dentistPatients = const [];
        });
      } else if (role == UserRole.dentist) {
        final apptResp = await service.getDentistAppointments();
        final patResp = await service.getDentistPatients();
        setState(() {
          _appointments = _extractList(apptResp.data, 'appointments');
          _dentistPatients = _extractList(patResp.data, 'patients');
        });
      } else {
        setState(() {
          _appointments = const [];
          _dentistPatients = const [];
        });
      }
    } catch (e) {
      setState(() => _error = _readError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<dynamic> _extractList(dynamic payload, String key) {
    if (payload is Map<String, dynamic>) {
      final value = payload[key];
      if (value is List) return value;
    }
    if (payload is List) return payload;
    return const [];
  }

  String _readError(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }
      return error.message ?? 'Request failed';
    }
    return error.toString();
  }

  Future<void> _updateStatus(String id, String status) async {
    setState(() => _updating = true);

    try {
      final service = ref.read(appointmentServiceProvider);
      await service.updateAdminAppointmentStatus(id, status);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Appointment marked as $status')),
        );
      }
      await _loadData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_readError(e))),
        );
      }
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(authNotifierProvider).valueOrNull?.user?.role;

    return Scaffold(
      appBar: AppBar(
        title: Text(role == UserRole.admin ? 'Appointments' : 'Dentist Workspace'),
        actions: [
          IconButton(onPressed: _loadData, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        ElevatedButton(onPressed: _loadData, child: const Text('Retry')),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadData,
                  child: role == UserRole.dentist
                      ? _DentistBoard(appointments: _appointments, patients: _dentistPatients)
                      : _AdminAppointments(
                          appointments: _appointments,
                          onStatus: _updateStatus,
                          disableActions: _updating,
                        ),
                ),
    );
  }
}

class _AdminAppointments extends StatelessWidget {
  const _AdminAppointments({
    required this.appointments,
    required this.onStatus,
    required this.disableActions,
  });

  final List<dynamic> appointments;
  final Future<void> Function(String id, String status) onStatus;
  final bool disableActions;

  @override
  Widget build(BuildContext context) {
    if (appointments.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 120),
          Center(child: Text('No appointments found')),
        ],
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: appointments.length,
      itemBuilder: (_, index) {
        final row = (appointments[index] as Map?) ?? const {};
        final id = row['_id']?.toString() ?? '';
        final patient = ((row['patient'] as Map?) ?? const {})['name']?.toString() ?? 'Unknown patient';
        final dentist = ((row['dentist'] as Map?) ?? const {})['name']?.toString() ?? 'No dentist';
        final service = row['service']?.toString() ?? '-';
        final status = row['status']?.toString() ?? 'pending';
        final date = row['appointmentDate']?.toString() ?? '-';
        final price = row['price']?.toString() ?? '0';

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        service,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                    ),
                    _StatusBadge(status: status),
                  ],
                ),
                const SizedBox(height: 8),
                Text('Patient: $patient'),
                Text('Dentist: $dentist'),
                Text('Date: $date'),
                Text('Price: \$$price'),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: PopupMenuButton<String>(
                    enabled: !disableActions && id.isNotEmpty,
                    onSelected: (value) => onStatus(id, value),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'approved', child: Text('Approve')),
                      PopupMenuItem(value: 'completed', child: Text('Complete')),
                      PopupMenuItem(value: 'rejected', child: Text('Reject')),
                      PopupMenuItem(value: 'cancelled', child: Text('Cancel')),
                    ],
                    child: const Chip(label: Text('Update status')),
                  ),
                )
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DentistBoard extends StatelessWidget {
  const _DentistBoard({required this.appointments, required this.patients});

  final List<dynamic> appointments;
  final List<dynamic> patients;

  @override
  Widget build(BuildContext context) {
    final available = appointments.where((item) {
      final row = (item as Map?) ?? const {};
      final status = row['status']?.toString() ?? '';
      return status == 'pending' || status == 'approved';
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        _PanelTitle('Available Appointments (${available.length})'),
        const SizedBox(height: 8),
        if (available.isEmpty)
          const Card(child: ListTile(title: Text('No available appointments')))
        else
          ...available.map((item) {
            final row = (item as Map?) ?? const {};
            final patient = ((row['patient'] as Map?) ?? const {})['name']?.toString() ?? 'Unknown patient';
            final service = row['service']?.toString() ?? '-';
            final status = row['status']?.toString() ?? '-';
            final date = row['appointmentDate']?.toString() ?? '-';
            final price = row['price']?.toString() ?? '0';
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text(service),
                subtitle: Text('Patient: $patient\nDate: $date\nPrice: \$$price'),
                isThreeLine: true,
                trailing: _StatusBadge(status: status),
              ),
            );
          }),
        const SizedBox(height: 14),
        _PanelTitle('Patients (${patients.length})'),
        const SizedBox(height: 8),
        if (patients.isEmpty)
          const Card(child: ListTile(title: Text('No patients available')))
        else
          ...patients.map((item) {
            final row = (item as Map?) ?? const {};
            final name = row['name']?.toString() ?? 'Unknown';
            final email = row['email']?.toString() ?? '-';
            final phone = row['phone']?.toString() ?? '-';
            final gender = row['gender']?.toString() ?? '-';
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?')),
                title: Text(name),
                subtitle: Text('$email\n$phone | $gender'),
                isThreeLine: true,
              ),
            );
          }),
      ],
    );
  }
}

class _PanelTitle extends StatelessWidget {
  const _PanelTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final s = status.toLowerCase();
    final color = switch (s) {
      'approved' => const Color(0xFF0EA5E9),
      'completed' => const Color(0xFF16A34A),
      'rejected' => const Color(0xFFDC2626),
      'cancelled' => const Color(0xFF7C3AED),
      _ => const Color(0xFF64748B),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 11),
      ),
    );
  }
}
