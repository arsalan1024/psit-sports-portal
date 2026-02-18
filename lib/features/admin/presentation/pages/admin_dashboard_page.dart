// lib/features/admin/presentation/pages/admin_dashboard_page.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../../../core/models/models.dart';
import '../../../../core/services/booking_service.dart';
import '../../../../core/services/facility_service.dart';
import '../../../../core/theme/app_theme.dart';

final _adminBookingsProvider =
    StreamProvider<List<BookingModel>>((ref) {
  return BookingService().allBookingsStream();
});

class AdminDashboardPage extends ConsumerStatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  ConsumerState<AdminDashboardPage> createState() =>
      _AdminDashboardPageState();
}

class _AdminDashboardPageState extends ConsumerState<AdminDashboardPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bookingsAsync = ref.watch(_adminBookingsProvider);

    return Scaffold(
      backgroundColor: AppTheme.surfaceColor,
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabCtrl,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: AppTheme.accentColor,
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: 'Bookings'),
            Tab(text: 'Facilities'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _OverviewTab(bookingsAsync: bookingsAsync),
          _AllBookingsTab(bookingsAsync: bookingsAsync),
          const _FacilitiesManagementTab(),
        ],
      ),
    );
  }
}

// ── Overview Tab ──────────────────────────────────────────────────────────────

class _OverviewTab extends StatelessWidget {
  final AsyncValue<List<BookingModel>> bookingsAsync;

  const _OverviewTab({required this.bookingsAsync});

  @override
  Widget build(BuildContext context) {
    return bookingsAsync.when(
      data: (bookings) {
        final confirmed =
            bookings.where((b) => b.status == BookingStatus.confirmed).length;
        final cancelled =
            bookings.where((b) => b.status == BookingStatus.cancelled).length;
        final completed =
            bookings.where((b) => b.status == BookingStatus.completed).length;

        // Group by facility
        final facilityCount = <String, int>{};
        for (final b in bookings) {
          facilityCount[b.facilityName] =
              (facilityCount[b.facilityName] ?? 0) + 1;
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Summary',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 17)),
              const SizedBox(height: 12),
              Row(
                children: [
                  _StatBox(
                      value: '${bookings.length}',
                      label: 'Total',
                      color: AppTheme.primaryColor),
                  const SizedBox(width: 10),
                  _StatBox(
                      value: '$confirmed',
                      label: 'Active',
                      color: AppTheme.successColor),
                  const SizedBox(width: 10),
                  _StatBox(
                      value: '$cancelled',
                      label: 'Cancelled',
                      color: AppTheme.errorColor),
                ],
              ),
              const SizedBox(height: 24),
              const Text('Bookings by Facility',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 17)),
              const SizedBox(height: 12),
              if (facilityCount.isNotEmpty)
                SizedBox(
                  height: 200,
                  child: BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      barGroups: facilityCount.entries
                          .toList()
                          .asMap()
                          .entries
                          .map((e) => BarChartGroupData(
                                x: e.key,
                                barRods: [
                                  BarChartRodData(
                                    toY: e.value.value.toDouble(),
                                    color: AppTheme.primaryColor,
                                    width: 16,
                                    borderRadius:
                                        BorderRadius.circular(4),
                                  ),
                                ],
                              ))
                          .toList(),
                      titlesData: FlTitlesData(
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (v, meta) {
                              final keys =
                                  facilityCount.keys.toList();
                              if (v.toInt() >= keys.length) {
                                return const SizedBox();
                              }
                              return Padding(
                                padding:
                                    const EdgeInsets.only(top: 4),
                                child: Text(
                                  keys[v.toInt()]
                                      .split(' ')
                                      .first,
                                  style: const TextStyle(
                                      fontSize: 9),
                                ),
                              );
                            },
                          ),
                        ),
                        leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: true)),
                        topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                      ),
                      gridData: const FlGridData(show: false),
                      borderData: FlBorderData(show: false),
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              const Text('Recent Activity',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 17)),
              const SizedBox(height: 12),
              ...bookings.take(5).map((b) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            b.statusColor.withOpacity(0.15),
                        child: Icon(Icons.sports,
                            color: b.statusColor, size: 18),
                      ),
                      title: Text(b.userName,
                          style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14)),
                      subtitle: Text(
                          '${b.facilityName} · ${b.timeSlot}',
                          style: const TextStyle(fontSize: 12)),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: b.statusColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          b.status.name,
                          style: TextStyle(
                              color: b.statusColor, fontSize: 11),
                        ),
                      ),
                    ),
                  )),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String value;
  final String label;
  final Color color;

  const _StatBox(
      {required this.value, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Text(value,
                style: TextStyle(
                    color: color,
                    fontSize: 26,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(color: color.withOpacity(0.7), fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

// ── All Bookings Tab ──────────────────────────────────────────────────────────

class _AllBookingsTab extends StatelessWidget {
  final AsyncValue<List<BookingModel>> bookingsAsync;

  const _AllBookingsTab({required this.bookingsAsync});

  @override
  Widget build(BuildContext context) {
    return bookingsAsync.when(
      data: (bookings) => ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: bookings.length,
        itemBuilder: (_, i) {
          final b = bookings[i];
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
                child: Text(
                  b.userName.isNotEmpty ? b.userName[0].toUpperCase() : '?',
                  style: const TextStyle(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.bold),
                ),
              ),
              title: Text('${b.userName} — ${b.facilityName}',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              subtitle: Text(
                  '${DateFormat('d MMM').format(b.bookingDate)} · ${b.timeSlot} · ${b.userRollNumber}',
                  style: const TextStyle(fontSize: 11)),
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: b.statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(b.status.name,
                    style: TextStyle(color: b.statusColor, fontSize: 10)),
              ),
            ),
          );
        },
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }
}

// ── Facilities Management Tab ─────────────────────────────────────────────────

class _FacilitiesManagementTab extends ConsumerWidget {
  const _FacilitiesManagementTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return StreamBuilder<List<FacilityModel>>(
      stream: FacilityService().facilitiesStream(),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final facilities = snap.data!;
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: facilities.length,
          itemBuilder: (_, i) {
            final f = facilities[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: f.isAvailable
                      ? AppTheme.successColor.withOpacity(0.15)
                      : AppTheme.errorColor.withOpacity(0.15),
                  child: Icon(Icons.sports,
                      color: f.isAvailable
                          ? AppTheme.successColor
                          : AppTheme.errorColor),
                ),
                title: Text(f.name,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('${f.typeLabel} · Capacity: ${f.capacity}'),
                trailing: Switch(
                  value: f.isAvailable,
                  onChanged: (v) => FacilityService()
                      .toggleAvailability(f.id, v),
                  activeColor: AppTheme.successColor,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
