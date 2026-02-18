// lib/core/services/booking_service.dart
//
// Scalability Design:
// • Bookings stored in sharded sub-collection by date (bookings/{facilityId}/slots/{YYYY-MM-DD})
// • Firestore transactions used for atomic slot reservation to prevent double-booking
// • Composite indexes on userId + bookingDate for fast user queries
// • Firestore Security Rules enforce one booking per user per slot per day
// • Cloud Functions (see /functions) handle booking expiry & status updates server-side

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';

class BookingService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const _uuid = Uuid();

  // ── Create Booking (Transactional) ────────────────────────────────────────
  Future<BookingModel> createBooking({
    required UserModel user,
    required FacilityModel facility,
    required DateTime date,
    required TimeSlot slot,
    required int playerCount,
    String? purpose,
  }) async {
    final dateKey = _dateKey(date);
    final slotDocRef = _db
        .collection('slot_locks')
        .doc('${facility.id}_${dateKey}_${slot.start}');

    final bookingId = _uuid.v4();
    final qrData =
        'psit-sports://$bookingId/${facility.id}/${dateKey}/${slot.start}';

    final booking = BookingModel(
      id: bookingId,
      userId: user.uid,
      userName: user.name,
      userRollNumber: user.rollNumber,
      facilityId: facility.id,
      facilityName: facility.name,
      bookingDate: date,
      timeSlot: slot.label,
      playerCount: playerCount,
      status: BookingStatus.confirmed,
      purpose: purpose,
      qrCode: qrData,
      createdAt: DateTime.now(),
    );

    // Atomic transaction to prevent race conditions / double booking
    await _db.runTransaction((txn) async {
      final slotDoc = await txn.get(slotDocRef);

      if (slotDoc.exists && slotDoc.data()?['isBooked'] == true) {
        throw Exception(
            'This slot has just been booked by someone else. Please choose another.');
      }

      // Lock the slot
      txn.set(slotDocRef, {
        'isBooked': true,
        'bookedBy': user.uid,
        'bookingId': bookingId,
        'facilityId': facility.id,
        'date': dateKey,
        'slot': slot.start,
        'lockedAt': FieldValue.serverTimestamp(),
      });

      // Create the booking document
      txn.set(
        _db.collection('bookings').doc(bookingId),
        booking.toFirestore(),
      );

      // Increment user booking count
      txn.update(_db.collection('users').doc(user.uid), {
        'bookingCount': FieldValue.increment(1),
      });

      // Update facility stats
      txn.set(
        _db
            .collection('facility_stats')
            .doc('${facility.id}_$dateKey'),
        {
          'facilityId': facility.id,
          'date': dateKey,
          'bookings': FieldValue.increment(1),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    });

    return booking;
  }

  // ── Cancel Booking ─────────────────────────────────────────────────────────
  Future<void> cancelBooking(BookingModel booking, String reason) async {
    final dateKey = _dateKey(booking.bookingDate);
    final slotKey = booking.timeSlot.split(' - ').first;
    final slotDocRef = _db
        .collection('slot_locks')
        .doc('${booking.facilityId}_${dateKey}_$slotKey');

    await _db.runTransaction((txn) async {
      txn.update(_db.collection('bookings').doc(booking.id), {
        'status': BookingStatus.cancelled.name,
        'cancelledAt': FieldValue.serverTimestamp(),
        'cancellationReason': reason,
      });

      // Release the slot
      txn.delete(slotDocRef);

      // Decrement counter
      txn.update(_db.collection('users').doc(booking.userId), {
        'bookingCount': FieldValue.increment(-1),
      });
    });
  }

  // ── Get Booked Slots for Facility on a Date ────────────────────────────────
  Future<Set<String>> getBookedSlots(String facilityId, DateTime date) async {
    final dateKey = _dateKey(date);
    final query = await _db
        .collection('slot_locks')
        .where('facilityId', isEqualTo: facilityId)
        .where('date', isEqualTo: dateKey)
        .get();

    return query.docs.map((d) => d.data()['slot'] as String).toSet();
  }

  // ── Real-time stream of booked slots ──────────────────────────────────────
  Stream<Set<String>> bookedSlotsStream(String facilityId, DateTime date) {
    final dateKey = _dateKey(date);
    return _db
        .collection('slot_locks')
        .where('facilityId', isEqualTo: facilityId)
        .where('date', isEqualTo: dateKey)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => d.data()['slot'] as String).toSet());
  }

  // ── User's Bookings ────────────────────────────────────────────────────────
  Stream<List<BookingModel>> userBookingsStream(String userId) {
    return _db
        .collection('bookings')
        .where('userId', isEqualTo: userId)
        .orderBy('bookingDate', descending: true)
        .limit(50)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => BookingModel.fromFirestore(d)).toList());
  }

  // ── Admin: All Bookings ────────────────────────────────────────────────────
  Stream<List<BookingModel>> allBookingsStream({DateTime? date}) {
    Query query = _db.collection('bookings').orderBy('createdAt', descending: true);
    if (date != null) {
      final start = DateTime(date.year, date.month, date.day);
      final end = start.add(const Duration(days: 1));
      query = query
          .where('bookingDate', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .where('bookingDate', isLessThan: Timestamp.fromDate(end));
    }
    return query
        .limit(100)
        .snapshots()
        .map((s) => s.docs.map(BookingModel.fromFirestore).toList());
  }

  // ── Check user's active bookings for today ─────────────────────────────────
  Future<int> getUserTodayBookingCount(String userId) async {
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final end = start.add(const Duration(days: 1));

    final snap = await _db
        .collection('bookings')
        .where('userId', isEqualTo: userId)
        .where('bookingDate',
            isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('bookingDate', isLessThan: Timestamp.fromDate(end))
        .where('status', isEqualTo: BookingStatus.confirmed.name)
        .get();

    return snap.size;
  }

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
