import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user.dart';
import '../providers/auth_provider.dart';
import '../services/payment_service.dart';

final paymentServiceProvider = Provider<PaymentService>((ref) {
  return PaymentService();
});

class PaymentsScreen extends ConsumerStatefulWidget {
  const PaymentsScreen({super.key});

  @override
  ConsumerState<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends ConsumerState<PaymentsScreen> {
  bool _loading = true;
  bool _processing = false;
  String? _error;
  List<dynamic> _payments = const [];
  List<dynamic> _payableAppointments = const [];
  Set<String> _paidAppointmentIds = <String>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final role = ref.read(authNotifierProvider).valueOrNull?.user?.role;
    final service = ref.read(paymentServiceProvider);

    try {
      if (role == UserRole.patient) {
        final responses = await Future.wait([
          service.getMyPayments(),
          service.getMyAppointments(),
        ]);

        final payments = _extractList(responses[0].data, 'payments');
        final appointments = _extractList(responses[1].data, 'appointments');

        final paidAppointmentIds = payments
            .where((p) => ((p as Map?)?['status']?.toString().toLowerCase() ?? '') == 'paid')
            .map((p) => ((p as Map?)?['appointment'] as Map?)?['_id']?.toString())
            .whereType<String>()
            .toSet();

        final completedAppointments = appointments.where((item) {
          if (item is! Map) return false;
          final status = (item['status'] ?? '').toString().toLowerCase();
          return status == 'completed';
        }).toList();

        setState(() {
          _payments = payments;
          _payableAppointments = completedAppointments;
          _paidAppointmentIds = paidAppointmentIds;
        });
      } else if (role == UserRole.admin) {
        final resp = await service.getAllPayments();
        setState(() {
          _payments = _extractList(resp.data, 'payments');
          _payableAppointments = const [];
          _paidAppointmentIds = <String>{};
        });
      } else {
        if (role == UserRole.dentist) {
          _redirectDentist();
        }
        setState(() {
          _payments = const [];
          _payableAppointments = const [];
          _paidAppointmentIds = <String>{};
          _error = role == UserRole.dentist ? null : 'Only admin can view payment history.';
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


  Map<String, dynamic> _extractMap(dynamic payload, String key) {
    if (payload is Map<String, dynamic>) {
      final value = payload[key];
      if (value is Map) {
        return Map<String, dynamic>.from(value as Map);
      }
    }
    return const {};
  }

  String _formatAmount(dynamic rawAmount) {
    final parsed = double.tryParse(rawAmount?.toString() ?? '0') ?? 0;
    return parsed.toStringAsFixed(2);
  }

  Color _statusColor(String status) {
    return switch (status.toLowerCase()) {
      'paid' => const Color(0xFF16A34A),
      'unpaid' => const Color(0xFFDC2626),
      _ => const Color(0xFF475569),
    };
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

  void _redirectDentist() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dentists are redirected to appointments.')),
      );
      Navigator.of(context).pushReplacementNamed('/appointments');
    });
  }

  Future<void> _makePayment(String appointmentId, double amount) async {
    final method = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Choose payment method'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, 'cash'),
            child: const Text('Cash'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, 'card'),
            child: const Text('Card'),
          ),
        ],
      ),
    );

    if (method == null) return;
    setState(() => _processing = true);

    try {
      final service = ref.read(paymentServiceProvider);
      final response = await service.makePayment(
        appointmentId,
        method: method,
        status: 'paid',
        amount: amount,
      );
      final payment = _extractMap(response.data, 'payment');

      if (payment.isNotEmpty && mounted) {
        setState(() {
          _payments = [payment, ..._payments];
          _paidAppointmentIds = {..._paidAppointmentIds, appointmentId};
        });
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payment marked as PAID')),
        );
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_readError(e))),
        );
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPatient = ref.watch(authNotifierProvider).valueOrNull?.user?.role == UserRole.patient;

    return Scaffold(
      appBar: AppBar(
        title: Text(isPatient ? 'My Payments' : 'Payments Center'),
        actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded))],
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
                        const SizedBox(height: 10),
                        ElevatedButton(onPressed: _load, child: const Text('Retry')),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      if (isPatient) ...[
                        _title('Appointment Payments'),
                        const SizedBox(height: 8),
                        if (_payableAppointments.isEmpty)
                          const Card(child: ListTile(title: Text('No completed appointments found')))
                        else
                          ..._payableAppointments.map((item) {
                            final row = (item as Map?) ?? const {};
                            final id = row['_id']?.toString() ?? '';
                            final service = row['service']?.toString() ?? '-';
                            final date = row['appointmentDate']?.toString() ?? '-';
                            final dentist = ((row['dentist'] as Map?) ?? const {})['name']?.toString() ?? '-';
                            final price = double.tryParse((row['price'] ?? '50').toString()) ?? 50;
                            final isPaid = id.isNotEmpty && _paidAppointmentIds.contains(id);

                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: ListTile(
                                title: Text(service, style: const TextStyle(fontWeight: FontWeight.w700)),
                                subtitle: Text('Dentist: $dentist\nDate: $date'),
                                isThreeLine: true,
                                trailing: isPaid
                                    ? _statusChip('paid')
                                    : FilledButton(
                                        onPressed: _processing || id.isEmpty ? null : () => _makePayment(id, price),
                                        child: Text('Pay \$${price.toStringAsFixed(2)}'),
                                      ),
                              ),
                            );
                          }),
                        const SizedBox(height: 14),
                      ],
                      if (!isPatient) ...[
                        _title('Payment History (${_payments.length})'),
                        const SizedBox(height: 8),
                        if (_payments.isEmpty)
                          const Card(child: ListTile(title: Text('No payments found')))
                        else
                          ..._payments.map((item) {
                            final row = (item as Map?) ?? const {};
                            final method = row['method']?.toString() ?? '-';
                            final status = row['status']?.toString() ?? '';
                            final appointment = (row['appointment'] as Map?) ?? const {};
                            final service = appointment['service']?.toString() ?? 'Appointment';
                            final patient = ((row['patient'] as Map?) ?? const {})['name']?.toString();

                            final safeStatus = status.trim().isEmpty ? 'paid' : status;
                            final amountText = _formatAmount(row['amount']);
                            final date = appointment['appointmentDate']?.toString() ?? '-';
                            final statusColor = _statusColor(safeStatus);

                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: ListTile(
                                title: Text(service),
                                subtitle: Text('Patient: ${patient ?? '-'} | Method: $method | Date: $date'),
                                trailing: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text('\$$amountText', style: const TextStyle(fontWeight: FontWeight.w800)),
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: statusColor.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        safeStatus.toUpperCase(),
                                        style: TextStyle(
                                          color: statusColor,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                      ],
                    ],
                  ),
                ),
    );
  }

  Widget _title(String value) {
    return Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700));
  }

  Widget _statusChip(String status) {
    final color = _statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 11),
      ),
    );
  }
}
