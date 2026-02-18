// lib/features/booking/presentation/pages/booking_confirmation_page.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:intl/intl.dart';
import 'package:animate_do/animate_do.dart';
import '../../../../core/models/models.dart';
import '../../../../core/services/booking_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/notification_service.dart';

final _confirmationBookingProvider =
    FutureProvider.family<BookingModel?, String>((ref, id) async {
  final snap = await BookingService()
      ._db // accessing private – use public helper below
      .collection('bookings')
      .doc(id)
      .get();
  if (!snap.exists) return null;
  return BookingModel.fromFirestore(snap);
});

// Workaround — inline fetch
class BookingConfirmationPage extends ConsumerWidget {
  final String bookingId;
  const BookingConfirmationPage({super.key, required this.bookingId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder(
      future: _fetchBooking(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (!snap.hasData || snap.data == null) {
          return Scaffold(
            body: Center(
                child: Text('Booking not found',
                    style:
                        TextStyle(color: AppTheme.errorColor))),
          );
        }
        return _ConfirmationContent(booking: snap.data!);
      },
    );
  }

  Future<BookingModel?> _fetchBooking() async {
    import 'package:cloud_firestore/cloud_firestore.dart';
    final doc = await FirebaseFirestore.instance
        .collection('bookings')
        .doc(bookingId)
        .get();
    if (!doc.exists) return null;
    final booking = BookingModel.fromFirestore(doc);
    await NotificationService.scheduleBookingReminder(booking);
    return booking;
  }
}

class _ConfirmationContent extends StatelessWidget {
  final BookingModel booking;
  const _ConfirmationContent({required this.booking});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfaceColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Booking Confirmed'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            FadeInDown(
              child: Container(
                width: 90,
                height: 90,
                decoration: const BoxDecoration(
                  color: AppTheme.successColor,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check,
                    color: Colors.white, size: 48),
              ),
            ),
            const SizedBox(height: 16),
            FadeInUp(
              child: const Text(
                'Booking Confirmed!',
                style: TextStyle(
                    fontSize: 24, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 4),
            FadeInUp(
              delay: const Duration(milliseconds: 100),
              child: Text(
                'Show this QR code at the facility entrance',
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ),
            const SizedBox(height: 24),
            // QR Code
            FadeIn(
              delay: const Duration(milliseconds: 200),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      QrImageView(
                        data: booking.qrCode ?? booking.id,
                        version: QrVersions.auto,
                        size: 200,
                        eyeStyle: const QrEyeStyle(
                          eyeShape: QrEyeShape.square,
                          color: AppTheme.primaryColor,
                        ),
                        dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.square,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Booking ID: ${booking.id.substring(0, 8).toUpperCase()}',
                        style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 12,
                            fontFamily: 'monospace'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            // Details Card
            FadeInUp(
              delay: const Duration(milliseconds: 300),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      _DetailRow(
                          icon: Icons.sports_cricket,
                          label: 'Facility',
                          value: booking.facilityName),
                      _DetailRow(
                          icon: Icons.calendar_today,
                          label: 'Date',
                          value: DateFormat('EEEE, d MMMM yyyy')
                              .format(booking.bookingDate)),
                      _DetailRow(
                          icon: Icons.access_time,
                          label: 'Time Slot',
                          value: booking.timeSlot),
                      _DetailRow(
                          icon: Icons.people,
                          label: 'Players',
                          value: '${booking.playerCount}'),
                      _DetailRow(
                          icon: Icons.flag_outlined,
                          label: 'Purpose',
                          value: booking.purpose ?? 'Practice'),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            // Rules
            FadeInUp(
              delay: const Duration(milliseconds: 400),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.warningColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppTheme.warningColor.withOpacity(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.warning_amber_outlined,
                            color: AppTheme.warningColor, size: 18),
                        SizedBox(width: 8),
                        Text('Important Notes',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppTheme.warningColor)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...[
                      'Arrive 10 minutes before your slot',
                      'Cancellation allowed up to 2 hours before slot',
                      'Carry your ID card for verification',
                      'Maintain cleanliness of the facility',
                    ].map((r) => Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('• ',
                                  style: TextStyle(
                                      color: AppTheme.warningColor)),
                              Expanded(
                                  child: Text(r,
                                      style: const TextStyle(
                                          fontSize: 12))),
                            ],
                          ),
                        )),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () => context.go('/home'),
              child: const Text('Back to Home'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => context.go('/my-bookings'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('View My Bookings'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTheme.primaryColor),
          const SizedBox(width: 12),
          Text('$label: ',
              style: const TextStyle(color: Colors.grey)),
          Expanded(
            child: Text(value,
                style:
                    const TextStyle(fontWeight: FontWeight.w600),
                textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}
