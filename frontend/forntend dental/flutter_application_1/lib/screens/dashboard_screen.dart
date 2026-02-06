import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user.dart';
import '../providers/auth_provider.dart';
import '../services/dashboard_service.dart';

final dashboardServiceProvider = Provider<DashboardService>((ref) {
  return DashboardService();
});

String _formatError(Object? e) {
  if (e == null) return 'An unexpected error occurred';
  if (e is String) return e;
  return e.toString();
}

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  Future<DashboardMetrics>? _metricsFuture;
  UserRole? _role;

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dental Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              await ref.read(authNotifierProvider.notifier).logout();
              if (context.mounted) {
                Navigator.of(context).pushReplacementNamed('/login');
              }
            },
          ),
        ],
      ),
      body: auth.when(
        data: (state) {
          final user = state.user;
          final name = user?.name ?? 'Guest';
          final role = user?.role;
          final roleText = role?.toString().split('.').last.toUpperCase() ?? 'NONE';

          if (_metricsFuture == null || _role != role) {
            _role = role;
            _metricsFuture = ref.read(dashboardServiceProvider).loadMetrics(role);
          }

          return FutureBuilder<DashboardMetrics>(
            future: _metricsFuture,
            builder: (context, snapshot) {
              final metrics = snapshot.data;

              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _HeroCard(name: name, roleText: roleText),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        const Expanded(child: _SectionTitle('Quick Overview')),
                        IconButton(
                          tooltip: 'Refresh data',
                          onPressed: () {
                            setState(() {
                              _metricsFuture = ref.read(dashboardServiceProvider).loadMetrics(role);
                            });
                          },
                          icon: const Icon(Icons.refresh_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (snapshot.connectionState == ConnectionState.waiting)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 18),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (snapshot.hasError)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(
                            _formatError(snapshot.error),
                            style: const TextStyle(color: Color(0xFFB91C1C)),
                          ),
                        ),
                      )
                    else
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          _MetricCard(
                            label: 'Total Patients',
                            value: '${metrics?.patientCount ?? 0}',
                            icon: Icons.people_alt_outlined,
                          ),
                          _MetricCard(
                            label: 'Active Appointments',
                            value: '${metrics?.activeAppointments ?? 0}',
                            icon: Icons.calendar_month_outlined,
                          ),
                          _MetricCard(
                            label: 'Completed',
                            value: '${metrics?.completedAppointments ?? 0}',
                            icon: Icons.task_alt_outlined,
                          ),
                        ],
                      ),
                    const SizedBox(height: 16),
                    const _SectionTitle('Actions'),
                    const SizedBox(height: 8),
                    if (role == UserRole.admin) ...[
                      _ActionCard(
                        title: 'Manage Patients',
                        subtitle: 'Create, edit, and organize patient records',
                        icon: Icons.groups_rounded,
                        color: const Color(0xFF1D4ED8),
                        onTap: () => Navigator.of(context).pushNamed('/patients'),
                      ),
                      const SizedBox(height: 10),
                      _ActionCard(
                        title: 'Manage Appointments',
                        subtitle: 'Approve, complete, reject, or cancel bookings',
                        icon: Icons.event_available_rounded,
                        color: const Color(0xFF0891B2),
                        onTap: () => Navigator.of(context).pushNamed('/appointments'),
                      ),
                      const SizedBox(height: 10),
                      _ActionCard(
                        title: 'Payments',
                        subtitle: 'View all patient payment records',
                        icon: Icons.payments_rounded,
                        color: const Color(0xFF7C3AED),
                        onTap: () => Navigator.of(context).pushNamed('/payments'),
                      ),
                    ] else if (role == UserRole.dentist) ...[
                      _ActionCard(
                        title: 'Appointments & Patients',
                        subtitle: 'See available appointments and patient details',
                        icon: Icons.medical_information_outlined,
                        color: const Color(0xFF0F766E),
                        onTap: () => Navigator.of(context).pushNamed('/appointments'),
                      ),
                    ] else if (role == UserRole.patient) ...[
                  _ActionCard(
                    title: 'My Payments',
                    subtitle: 'Pay completed appointments and view payment history',
                    icon: Icons.credit_card_rounded,
                    color: const Color(0xFF0EA5A4),
                    onTap: () => Navigator.of(context).pushNamed('/payments'),
                  ),
                ] else ...[
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(14),
                          child: Text('No management actions for this role yet.'),
                        ),
                      )
                    ],
                  ],
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_formatError(e), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => ref.read(authNotifierProvider.notifier).initialize(),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.name, required this.roleText});

  final String name;
  final String roleText;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1D4ED8), Color(0xFF0EA5E9)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x4D1D4ED8),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 22,
            backgroundColor: Color(0x40FFFFFF),
            child: Icon(Icons.person_outline_rounded, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome back, $name',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Role: $roleText',
                  style: const TextStyle(color: Color(0xE6FFFFFF)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: Color(0xFF0F172A),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value, required this.icon});

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 180,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: const Color(0xFFE0ECFF),
                child: Icon(icon, color: const Color(0xFF1D4ED8)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      label,
                      style: const TextStyle(color: Color(0xFF475569), fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Ink(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Colors.white,
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: color.withValues(alpha: 0.14),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(color: Color(0xFF475569), fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: Color(0xFF64748B),
            ),
          ],
        ),
      ),
    );
  }
}
