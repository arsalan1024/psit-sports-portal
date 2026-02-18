// lib/features/booking/presentation/pages/booking_page.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import '../../../../core/models/models.dart';
import '../../../../core/services/facility_service.dart';
import '../../../../core/services/booking_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/providers/auth_provider.dart';

final _bookingServiceProvider =
    Provider<BookingService>((ref) => BookingService());

final _bookedSlotsProvider =
    StreamProvider.family<Set<String>, ({String facilityId, DateTime date})>(
        (ref, args) {
  return ref
      .watch(_bookingServiceProvider)
      .bookedSlotsStream(args.facilityId, args.date);
});

class BookingPage extends ConsumerStatefulWidget {
  final String facilityId;
  const BookingPage({super.key, required this.facilityId});

  @override
  ConsumerState<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends ConsumerState<BookingPage> {
  DateTime _selectedDay = DateTime.now();
  DateTime _focusedDay = DateTime.now();
  TimeSlot? _selectedSlot;
  int _playerCount = 1;
  String _purpose = 'Practice';
  bool _isSubmitting = false;

  static const _purposes = ['Practice', 'Friendly Match', 'Tournament', 'Coaching', 'Personal'];

  @override
  Widget build(BuildContext context) {
    final bookedAsync = ref.watch(_bookedSlotsProvider(
        (facilityId: widget.facilityId, date: _selectedDay)));

    return Scaffold(
      backgroundColor: AppTheme.surfaceColor,
      appBar: AppBar(
        title: const Text('Book Facility'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Calendar
            Container(
              color: Colors.white,
              child: TableCalendar(
                firstDay: DateTime.now(),
                lastDay: DateTime.now().add(const Duration(days: 14)),
                focusedDay: _focusedDay,
                selectedDayPredicate: (day) =>
                    isSameDay(_selectedDay, day),
                onDaySelected: (selected, focused) {
                  setState(() {
                    _selectedDay = selected;
                    _focusedDay = focused;
                    _selectedSlot = null;
                  });
                },
                calendarStyle: const CalendarStyle(
                  selectedDecoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    shape: BoxShape.circle,
                  ),
                  todayDecoration: BoxDecoration(
                    color: AppTheme.accentColor,
                    shape: BoxShape.circle,
                  ),
                ),
                headerStyle: const HeaderStyle(
                  formatButtonVisible: false,
                  titleCentered: true,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Select Time Slot — ${DateFormat('EEEE, d MMM').format(_selectedDay)}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 6),
                  Text('Operating hours: 6:00 AM – 10:00 PM',
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                  const SizedBox(height: 16),
                  // Slots
                  bookedAsync.when(
                    data: (booked) {
                      final slots = TimeSlot.generateDailySlots();
                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: slots.map((slot) {
                          final isBooked = booked.contains(slot.start);
                          final isSelected =
                              _selectedSlot?.start == slot.start;
                          final isPast = _isPastSlot(slot);

                          Color bg;
                          Color text;
                          if (isPast || isBooked) {
                            bg = Colors.grey.shade200;
                            text = Colors.grey.shade400;
                          } else if (isSelected) {
                            bg = AppTheme.primaryColor;
                            text = Colors.white;
                          } else {
                            bg = AppTheme.successColor.withOpacity(0.12);
                            text = AppTheme.successColor;
                          }

                          return GestureDetector(
                            onTap: (isPast || isBooked)
                                ? null
                                : () => setState(
                                    () => _selectedSlot = slot),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: bg,
                                borderRadius:
                                    BorderRadius.circular(8),
                                border: isSelected
                                    ? Border.all(
                                        color: AppTheme.primaryColor,
                                        width: 2)
                                    : null,
                              ),
                              child: Column(
                                children: [
                                  Text(slot.start,
                                      style: TextStyle(
                                          color: text,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13)),
                                  if (isBooked)
                                    Text('Booked',
                                        style: TextStyle(
                                            color: text, fontSize: 9)),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      );
                    },
                    loading: () => const Center(
                        child: CircularProgressIndicator()),
                    error: (e, _) => Text('Error: $e'),
                  ),
                  const SizedBox(height: 24),
                  // Legend
                  Row(
                    children: [
                      _LegendDot(color: AppTheme.successColor.withOpacity(0.3), label: 'Available'),
                      const SizedBox(width: 16),
                      _LegendDot(color: AppTheme.primaryColor, label: 'Selected', textColor: Colors.white),
                      const SizedBox(width: 16),
                      _LegendDot(color: Colors.grey.shade200, label: 'Booked/Past'),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 16),

                  // Player count
                  Text('Number of Players',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      IconButton(
                        onPressed: _playerCount > 1
                            ? () =>
                                setState(() => _playerCount--)
                            : null,
                        icon: const Icon(Icons.remove_circle_outline),
                        color: AppTheme.primaryColor,
                      ),
                      Container(
                        width: 48,
                        alignment: Alignment.center,
                        child: Text('$_playerCount',
                            style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold)),
                      ),
                      IconButton(
                        onPressed: _playerCount < 22
                            ? () =>
                                setState(() => _playerCount++)
                            : null,
                        icon: const Icon(Icons.add_circle_outline),
                        color: AppTheme.primaryColor,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Purpose
                  Text('Purpose',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: _purposes
                        .map((p) => ChoiceChip(
                              label: Text(p),
                              selected: _purpose == p,
                              onSelected: (_) =>
                                  setState(() => _purpose = p),
                              selectedColor: AppTheme.primaryColor,
                              labelStyle: TextStyle(
                                  color: _purpose == p
                                      ? Colors.white
                                      : Colors.grey.shade700),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 32),

                  // Confirm Button
                  ElevatedButton.icon(
                    onPressed: (_selectedSlot == null || _isSubmitting)
                        ? null
                        : _confirmBooking,
                    icon: _isSubmitting
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : const Icon(Icons.check_circle_outline),
                    label: Text(_selectedSlot == null
                        ? 'Select a Time Slot'
                        : 'Confirm Booking — ${_selectedSlot!.label}'),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _isPastSlot(TimeSlot slot) {
    if (!isSameDay(_selectedDay, DateTime.now())) return false;
    final now = DateTime.now();
    final slotHour = int.parse(slot.start.split(':')[0]);
    return now.hour >= slotHour;
  }

  Future<void> _confirmBooking() async {
    setState(() => _isSubmitting = true);

    try {
      final userAsync = await ref.read(currentUserProfileProvider.future);
      final facility = await FacilityService().getFacility(widget.facilityId);

      if (userAsync == null || facility == null) {
        throw Exception('Could not load user or facility data.');
      }

      // Check today's booking limit (max 2 per day)
      final todayCount = await ref
          .read(_bookingServiceProvider)
          .getUserTodayBookingCount(userAsync.uid);

      if (todayCount >= 2) {
        throw Exception(
            'You can only make 2 bookings per day. Please cancel an existing booking first.');
      }

      final booking = await ref.read(_bookingServiceProvider).createBooking(
            user: userAsync,
            facility: facility,
            date: _selectedDay,
            slot: _selectedSlot!,
            playerCount: _playerCount,
            purpose: _purpose,
          );

      if (!mounted) return;
      context.go('/booking/confirmation/${booking.id}');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  final Color textColor;

  const _LegendDot(
      {required this.color,
      required this.label,
      this.textColor = const Color(0xFF666666)});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 11, color: textColor)),
      ],
    );
  }
}
