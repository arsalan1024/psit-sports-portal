// lib/features/booking/presentation/pages/my_bookings_page.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/models/models.dart';
import '../../../../core/services/booking_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/providers/auth_provider.dart';

final _userBookingsProvider =
    StreamProvider.autoDispose<List<BookingModel>>((ref) async* {
  final user = await ref.watch(currentUserProfileProvider.future);
  if (user == null) return;
  yield* BookingService().userBookingsStream(user.uid);
});

class MyBookingsPage extends ConsumerWidget {
  const MyBookingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookingsAsync = ref.watch(_userBookingsProvider);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppTheme.surfaceColor,
        appBar: AppBar(
          title: const Text('My Bookings'),
          backgroundColor: AppTheme.primaryColor,
          foregroundColor: Colors.white,
          automaticallyImplyLeading: false,
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            indicatorColor: AppTheme.accentColor,
            tabs: [
              Tab(text: 'Upcoming'),
              Tab(text: 'Completed'),
              Tab(text: 'Cancelled'),
            ],
          ),
        ),
        body: bookingsAsync.when(
          data: (bookings) {
            final upcoming = bookings
                .where((b) =>
                    b.status == BookingStatus.confirmed &&
                    b.bookingDate.isAfter(DateTime.now()))
                .toList();
            final completed = bookings
                .where((b) =>
                    b.status == BookingStatus.completed ||
                    (b.status == BookingStatus.confirmed &&
                        b.bookingDate.isBefore(DateTime.now())))
                .toList();
            final cancelled = bookings
                .where((b) => b.status == BookingStatus.cancelled)
                .toList();

            return TabBarView(
              children: [
                _BookingList(bookings: upcoming, emptyMsg: 'No upcoming bookings', showCancel: true),
                _BookingList(bookings: completed, emptyMsg: 'No completed bookings'),
                _BookingList(bookings: cancelled, emptyMsg: 'No cancelled bookings'),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
        ),
      ),
    );
  }
}

class _BookingList extends ConsumerWidget {
  final List<BookingModel> bookings;
  final String emptyMsg;
  final bool showCancel;

  const _BookingList(
      {required this.bookings,
      required this.emptyMsg,
      this.showCancel = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (bookings.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.calendar_today_outlined,
                size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            Text(emptyMsg,
                style: TextStyle(color: Colors.grey.shade500)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: bookings.length,
      itemBuilder: (_, i) => _BookingCard(
          booking: bookings[i], showCancel: showCancel, ref: ref),
    );
  }
}

class _BookingCard extends StatelessWidget {
  final BookingModel booking;
  final bool showCancel;
  final WidgetRef ref;

  const _BookingCard(
      {required this.booking,
      required this.showCancel,
      required this.ref});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    booking.facilityName,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: booking.statusColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    booking.status.name.toUpperCase(),
                    style: TextStyle(
                        color: booking.statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _Row(Icons.calendar_today,
                DateFormat('EEE, d MMM yyyy').format(booking.bookingDate)),
            const SizedBox(height: 4),
            _Row(Icons.access_time, booking.timeSlot),
            const SizedBox(height: 4),
            _Row(Icons.people_outline, '${booking.playerCount} players'),
            if (booking.purpose != null) ...[
              const SizedBox(height: 4),
              _Row(Icons.flag_outlined, booking.purpose!),
            ],
            const SizedBox(height: 4),
            _Row(Icons.confirmation_number_outlined,
                booking.id.substring(0, 8).toUpperCase()),
            if (showCancel) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _showCancelDialog(context),
                icon: const Icon(Icons.cancel_outlined,
                    color: AppTheme.errorColor, size: 18),
                label: const Text('Cancel Booking',
                    style: TextStyle(color: AppTheme.errorColor)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppTheme.errorColor),
                  minimumSize: const Size(double.infinity, 40),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _showCancelDialog(BuildContext context) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _CancelDialog(),
    );
    if (reason == null) return;

    try {
      await BookingService().cancelBooking(booking, reason);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Booking cancelled successfully'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String text;

  const _Row(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: Colors.grey),
        const SizedBox(width: 6),
        Text(text, style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
      ],
    );
  }
}

class _CancelDialog extends StatefulWidget {
  @override
  State<_CancelDialog> createState() => _CancelDialogState();
}

class _CancelDialogState extends State<_CancelDialog> {
  String _reason = 'Change of plans';
  final _reasons = [
    'Change of plans',
    'Weather conditions',
    'Emergency',
    'Rescheduled',
    'Other',
  ];

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Cancel Booking'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Please select a reason:'),
          const SizedBox(height: 12),
          ..._reasons.map(
            (r) => RadioListTile<String>(
              dense: true,
              title: Text(r),
              value: r,
              groupValue: _reason,
              onChanged: (v) => setState(() => _reason = v!),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Back'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, _reason),
          style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor),
          child: const Text('Confirm Cancel'),
        ),
      ],
    );
  }
}
