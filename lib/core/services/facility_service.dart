// lib/core/services/facility_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/models.dart';

class FacilityService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── All Facilities Stream ──────────────────────────────────────────────────
  Stream<List<FacilityModel>> facilitiesStream() {
    return _db
        .collection('facilities')
        .where('isAvailable', isEqualTo: true)
        .snapshots()
        .map((s) => s.docs.map(FacilityModel.fromFirestore).toList());
  }

  // ── Single Facility ────────────────────────────────────────────────────────
  Future<FacilityModel?> getFacility(String id) async {
    final doc = await _db.collection('facilities').doc(id).get();
    if (!doc.exists) return null;
    return FacilityModel.fromFirestore(doc);
  }

  Stream<FacilityModel?> facilityStream(String id) {
    return _db
        .collection('facilities')
        .doc(id)
        .snapshots()
        .map((d) => d.exists ? FacilityModel.fromFirestore(d) : null);
  }

  // ── Admin: Toggle availability ─────────────────────────────────────────────
  Future<void> toggleAvailability(String facilityId, bool isAvailable) async {
    await _db
        .collection('facilities')
        .doc(facilityId)
        .update({'isAvailable': isAvailable});
  }

  // ── Admin: Add/Update Facility ─────────────────────────────────────────────
  Future<void> saveFacility(FacilityModel facility) async {
    if (facility.id.isEmpty) {
      await _db.collection('facilities').add(facility.toFirestore());
    } else {
      await _db
          .collection('facilities')
          .doc(facility.id)
          .set(facility.toFirestore(), SetOptions(merge: true));
    }
  }

  // ── Seed sample PSIT facilities (run once) ─────────────────────────────────
  Future<void> seedFacilities() async {
    final facilities = [
      {
        'name': 'Main Cricket Ground',
        'type': 'cricket',
        'description':
            'Full-size turf cricket ground with professional pitch and nets for practice.',
        'location': 'Block A, South Campus',
        'imageUrl': 'https://images.unsplash.com/photo-1531415074968-036ba1b575da?w=800',
        'capacity': 22,
        'maxBookingHours': 3,
        'amenities': ['Floodlights', 'Pavilion', 'Scoreboard', 'Nets'],
        'isIndoor': false,
        'isAvailable': true,
        'bookingFeePerHour': null,
      },
      {
        'name': 'Football Field',
        'type': 'football',
        'description':
            'FIFA-standard football field with natural grass and goal posts.',
        'location': 'Block B, West Campus',
        'imageUrl': 'https://images.unsplash.com/photo-1579952363873-27f3bade9f55?w=800',
        'capacity': 22,
        'maxBookingHours': 2,
        'amenities': ['Floodlights', 'Changing Rooms', 'Referee Stand'],
        'isIndoor': false,
        'isAvailable': true,
        'bookingFeePerHour': null,
      },
      {
        'name': 'Indoor Badminton Courts',
        'type': 'badminton',
        'description':
            '4 synthetic badminton courts in a fully enclosed hall with proper lighting.',
        'location': 'Sports Complex, Ground Floor',
        'imageUrl': 'https://images.unsplash.com/photo-1626224583764-f87db24ac4ea?w=800',
        'capacity': 8,
        'maxBookingHours': 2,
        'amenities': ['Air Cooled', 'Equipment Rental', 'Spectator Seating'],
        'isIndoor': true,
        'isAvailable': true,
        'bookingFeePerHour': null,
      },
      {
        'name': 'Basketball Court',
        'type': 'basketball',
        'description': 'Outdoor concrete basketball court with nets.',
        'location': 'Block C, East Campus',
        'imageUrl': 'https://images.unsplash.com/photo-1504450758481-7338eba7524a?w=800',
        'capacity': 10,
        'maxBookingHours': 2,
        'amenities': ['Floodlights', 'Bleachers'],
        'isIndoor': false,
        'isAvailable': true,
        'bookingFeePerHour': null,
      },
      {
        'name': 'Table Tennis Room',
        'type': 'tableTennis',
        'description': '6 TT tables in a dedicated air-conditioned room.',
        'location': 'Sports Complex, First Floor',
        'imageUrl': 'https://images.unsplash.com/photo-1611251135345-18c56206b863?w=800',
        'capacity': 12,
        'maxBookingHours': 1,
        'amenities': ['Air Conditioned', 'Equipment Available', 'Locker'],
        'isIndoor': true,
        'isAvailable': true,
        'bookingFeePerHour': null,
      },
      {
        'name': 'Gymkhana',
        'type': 'gymkhana',
        'description':
            'Modern gym with cardio machines, free weights, and resistance equipment.',
        'location': 'Sports Complex, Second Floor',
        'imageUrl': 'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?w=800',
        'capacity': 30,
        'maxBookingHours': 2,
        'amenities': [
          'Air Conditioned',
          'Personal Locker',
          'Shower',
          'Trainer Available'
        ],
        'isIndoor': true,
        'isAvailable': true,
        'bookingFeePerHour': null,
      },
      {
        'name': 'Volleyball Court',
        'type': 'volleyball',
        'description': 'Sand volleyball court with professional net.',
        'location': 'Block D, North Campus',
        'imageUrl': 'https://images.unsplash.com/photo-1592656094267-764a45160876?w=800',
        'capacity': 12,
        'maxBookingHours': 2,
        'amenities': ['Floodlights'],
        'isIndoor': false,
        'isAvailable': true,
        'bookingFeePerHour': null,
      },
      {
        'name': 'Athletics Track',
        'type': 'athletics',
        'description': '400m synthetic athletics track with 8 lanes.',
        'location': 'North Campus Periphery',
        'imageUrl': 'https://images.unsplash.com/photo-1552674605-db6ffd4facb5?w=800',
        'capacity': 50,
        'maxBookingHours': 2,
        'amenities': ['Floodlights', 'Long Jump Pit', 'High Jump Mats'],
        'isIndoor': false,
        'isAvailable': true,
        'bookingFeePerHour': null,
      },
    ];

    final batch = _db.batch();
    for (final f in facilities) {
      final ref = _db.collection('facilities').doc();
      batch.set(ref, f);
    }
    await batch.commit();
  }
}
