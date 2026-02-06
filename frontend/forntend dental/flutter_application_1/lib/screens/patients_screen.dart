import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/patient_provider.dart';
import '../services/appointment_service.dart';
import '../utils/validators.dart';

class PatientsScreen extends ConsumerWidget {
  const PatientsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final patientsState = ref.watch(patientsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Patients Registry'),
        actions: [
          IconButton(
            onPressed: () => ref.read(patientsProvider.notifier).fetch(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openPatientForm(context, ref),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Add Patient'),
      ),
      body: patientsState.when(
        data: (patients) {
          if (patients.isEmpty) {
            return const Center(child: Text('No patients found.'));
          }

          return RefreshIndicator(
            onRefresh: () async => ref.read(patientsProvider.notifier).fetch(),
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: patients.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      'Total Patients: ${patients.length}',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                  );
                }

                final patient = patients[index - 1] as Map? ?? const {};
                final name = patient['name']?.toString() ?? 'Unknown';
                final email = patient['email']?.toString() ?? 'No email';
                final phone = patient['phone']?.toString() ?? '-';
                final gender = patient['gender']?.toString() ?? '-';
                final id = patient['_id']?.toString() ?? '';

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFFE2ECFF),
                      child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?'),
                    ),
                    title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('$email\n$phone | $gender'),
                    isThreeLine: true,
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) async {
                        if (value == 'edit') {
                          await _openPatientForm(context, ref, existing: patient);
                          return;
                        }

                        if (value == 'appointment' && id.isNotEmpty) {
                          await _openAppointmentForm(context, patient);
                          return;
                        }

                        if (value == 'delete' && id.isNotEmpty) {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: const Text('Delete patient'),
                              content: Text('Delete $name permanently?'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context, false),
                                  child: const Text('Cancel'),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  style: FilledButton.styleFrom(backgroundColor: Colors.red),
                                  child: const Text('Delete'),
                                ),
                              ],
                            ),
                          );

                          if (confirmed == true) {
                            try {
                              await ref.read(patientsProvider.notifier).deletePatient(id);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Patient deleted')),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(e.toString())),
                                );
                              }
                            }
                          }
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'appointment', child: Text('Make Appointment')),
                        PopupMenuItem(value: 'edit', child: Text('Edit')),
                        PopupMenuItem(value: 'delete', child: Text('Delete')),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(e.toString(), textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () => ref.read(patientsProvider.notifier).fetch(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openAppointmentForm(BuildContext context, Map patient) async {
    final patientId = patient['_id']?.toString() ?? '';
    if (patientId.isEmpty) return;

    final service = AppointmentService();

    List<dynamic> dentists = const [];
    try {
      final resp = await service.getDentists();
      final payload = resp.data;
      if (payload is Map<String, dynamic>) {
        dentists = (payload['dentists'] as List?) ?? const [];
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load dentists: $e')),
        );
      }
      return;
    }

    if (dentists.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No dentists found. Create dentist users first.')),
        );
      }
      return;
    }

    final formKey = GlobalKey<FormState>();
    final serviceCtrl = TextEditingController();
    final priceCtrl = TextEditingController(text: '50');
    DateTime? selectedDate;
    String? dentistId = (dentists.first as Map?)?['_id']?.toString();

    if (!context.mounted) return;

    final shouldSubmit = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text('Make Appointment for ${patient['name'] ?? 'Patient'}'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: dentistId,
                    decoration: const InputDecoration(labelText: 'Dentist'),
                    items: dentists.map((d) {
                      final row = (d as Map?) ?? const {};
                      final id = row['_id']?.toString() ?? '';
                      final name = row['name']?.toString() ?? 'Dentist';
                      final email = row['email']?.toString() ?? '';
                      return DropdownMenuItem(
                        value: id,
                        child: Text('$name ($email)'),
                      );
                    }).toList(),
                    onChanged: (value) => setState(() => dentistId = value),
                    validator: (value) =>
                        (value == null || value.isEmpty) ? 'Dentist required' : null,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: serviceCtrl,
                    decoration: const InputDecoration(labelText: 'Service'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Service required' : null,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: priceCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Price'),
                    validator: (v) {
                      final p = double.tryParse((v ?? '').trim());
                      if (p == null || p <= 0) return 'Price must be greater than 0';
                      return null;
                    },
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final pickedDate = await showDatePicker(
                        context: context,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                        initialDate: DateTime.now(),
                      );
                      if (pickedDate == null) return;
                      if (!context.mounted) return;

                      final pickedTime = await showTimePicker(
                        context: context,
                        initialTime: const TimeOfDay(hour: 9, minute: 0),
                      );
                      if (pickedTime == null) return;

                      setState(() {
                        selectedDate = DateTime(
                          pickedDate.year,
                          pickedDate.month,
                          pickedDate.day,
                          pickedTime.hour,
                          pickedTime.minute,
                        );
                      });
                    },
                    icon: const Icon(Icons.calendar_month),
                    label: Text(
                      selectedDate == null ? 'Select date & time' : selectedDate.toString(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() != true) return;
                if (selectedDate == null) return;
                Navigator.pop(context, true);
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );

    if (shouldSubmit != true || selectedDate == null || dentistId == null) return;

    try {
      await service.createAdminAppointment({
        'patientId': patientId,
        'dentistId': dentistId,
        'service': serviceCtrl.text.trim(),
        'appointmentDate': selectedDate!.toIso8601String(),
        'price': double.parse(priceCtrl.text.trim()),
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Appointment created successfully')),
        );
      }
    } on DioException catch (e) {
      final msg = e.response?.data is Map ? e.response?.data['message']?.toString() : e.message;
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg ?? 'Failed to create appointment')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _openPatientForm(
    BuildContext context,
    WidgetRef ref, {
    Map? existing,
  }) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?['name']?.toString());
    final emailCtrl = TextEditingController(text: existing?['email']?.toString());
    final phoneCtrl = TextEditingController(text: existing?['phone']?.toString());
    final passwordCtrl = TextEditingController();
    String gender = existing?['gender']?.toString() ?? 'male';

    final isEdit = existing != null;
    final id = existing?['_id']?.toString() ?? '';

    final shouldSubmit = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(isEdit ? 'Edit Patient' : 'Add Patient'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Name'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Name required' : null,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: emailCtrl,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: Validators.email,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: phoneCtrl,
                    decoration: const InputDecoration(labelText: 'Phone'),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: gender,
                    decoration: const InputDecoration(labelText: 'Gender'),
                    items: const [
                      DropdownMenuItem(value: 'male', child: Text('Male')),
                      DropdownMenuItem(value: 'female', child: Text('Female')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => gender = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: passwordCtrl,
                    decoration: InputDecoration(
                      labelText: isEdit ? 'Password (optional)' : 'Password',
                    ),
                    obscureText: true,
                    validator: (v) {
                      if (!isEdit) return Validators.password(v);
                      if (v == null || v.isEmpty) return null;
                      return v.length < 6 ? 'Minimum 6 characters' : null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() != true) return;
                Navigator.pop(context, true);
              },
              child: Text(isEdit ? 'Save' : 'Create'),
            ),
          ],
        ),
      ),
    );

    if (shouldSubmit != true) return;

    final payload = <String, dynamic>{
      'name': nameCtrl.text.trim(),
      'email': emailCtrl.text.trim(),
      'phone': phoneCtrl.text.trim(),
      'gender': gender,
    };
    if (passwordCtrl.text.trim().isNotEmpty) {
      payload['password'] = passwordCtrl.text.trim();
    }

    try {
      if (isEdit) {
        await ref.read(patientsProvider.notifier).updatePatient(id, payload);
      } else {
        await ref.read(patientsProvider.notifier).createPatient(payload);
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(isEdit ? 'Patient updated successfully' : 'Patient created')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }
}
