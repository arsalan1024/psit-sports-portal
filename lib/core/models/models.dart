// lib/core/models/user_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole { student, faculty, admin, sportsIncharge }

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String rollNumber;    // e.g. "2021-CS-001"
  final String department;
  final String phoneNumber;
  final UserRole role;
  final String? profileImageUrl;
  final int bookingCount;
  final bool isActive;
  final DateTime createdAt;

  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.rollNumber,
    required this.department,
    required this.phoneNumber,
    this.role = UserRole.student,
    this.profileImageUrl,
    this.bookingCount = 0,
    this.isActive = true,
    required this.createdAt,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      rollNumber: data['rollNumber'] ?? '',
      department: data['department'] ?? '',
      phoneNumber: data['phoneNumber'] ?? '',
      role: UserRole.values.firstWhere(
        (r) => r.name == data['role'],
        orElse: () => UserRole.student,
      ),
      profileImageUrl: data['profileImageUrl'],
      bookingCount: data['bookingCount'] ?? 0,
      isActive: data['isActive'] ?? true,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'email': email,
        'rollNumber': rollNumber,
        'department': department,
        'phoneNumber': phoneNumber,
        'role': role.name,
        'profileImageUrl': profileImageUrl,
        'bookingCount': bookingCount,
        'isActive': isActive,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  UserModel copyWith({
    String? name,
    String? phoneNumber,
    String? profileImageUrl,
    UserRole? role,
    int? bookingCount,
    bool? isActive,
  }) {
    return UserModel(
      uid: uid,
      name: name ?? this.name,
      email: email,
      rollNumber: rollNumber,
      department: department,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      role: role ?? this.role,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      bookingCount: bookingCount ?? this.bookingCount,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
    );
  }
}

// ─────────────────────────────────────────────
// lib/core/models/facility_model.dart

enum FacilityType {
  cricket,
  football,
  basketball,
  badminton,
  tennis,
  volleyball,
  tableTennis,
  gymkhana,
  swimmingPool,
  athletics,
}

class FacilityModel {
  final String id;
  final String name;
  final FacilityType type;
  final String description;
  final String location;
  final String imageUrl;
  final int capacity;           // max players at once
  final int maxBookingHours;    // max hrs per slot
  final List<String> amenities;
  final bool isIndoor;
  final bool isAvailable;
  final Map<String, List<String>> weeklySchedule; // day → blocked slots
  final double? bookingFeePerHour; // null = free

  const FacilityModel({
    required this.id,
    required this.name,
    required this.type,
    required this.description,
    required this.location,
    required this.imageUrl,
    required this.capacity,
    this.maxBookingHours = 2,
    required this.amenities,
    this.isIndoor = false,
    this.isAvailable = true,
    this.weeklySchedule = const {},
    this.bookingFeePerHour,
  });

  factory FacilityModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return FacilityModel(
      id: doc.id,
      name: data['name'] ?? '',
      type: FacilityType.values.firstWhere(
        (t) => t.name == data['type'],
        orElse: () => FacilityType.cricket,
      ),
      description: data['description'] ?? '',
      location: data['location'] ?? '',
      imageUrl: data['imageUrl'] ?? '',
      capacity: data['capacity'] ?? 10,
      maxBookingHours: data['maxBookingHours'] ?? 2,
      amenities: List<String>.from(data['amenities'] ?? []),
      isIndoor: data['isIndoor'] ?? false,
      isAvailable: data['isAvailable'] ?? true,
      weeklySchedule:
          (data['weeklySchedule'] as Map<String, dynamic>?)?.map(
                (k, v) => MapEntry(k, List<String>.from(v)),
              ) ??
              {},
      bookingFeePerHour: data['bookingFeePerHour']?.toDouble(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'type': type.name,
        'description': description,
        'location': location,
        'imageUrl': imageUrl,
        'capacity': capacity,
        'maxBookingHours': maxBookingHours,
        'amenities': amenities,
        'isIndoor': isIndoor,
        'isAvailable': isAvailable,
        'weeklySchedule': weeklySchedule,
        'bookingFeePerHour': bookingFeePerHour,
      };

  String get typeLabel {
    switch (type) {
      case FacilityType.cricket:
        return 'Cricket Ground';
      case FacilityType.football:
        return 'Football Field';
      case FacilityType.basketball:
        return 'Basketball Court';
      case FacilityType.badminton:
        return 'Badminton Court';
      case FacilityType.tennis:
        return 'Tennis Court';
      case FacilityType.volleyball:
        return 'Volleyball Court';
      case FacilityType.tableTennis:
        return 'Table Tennis Room';
      case FacilityType.gymkhana:
        return 'Gymkhana';
      case FacilityType.swimmingPool:
        return 'Swimming Pool';
      case FacilityType.athletics:
        return 'Athletics Track';
    }
  }
}

// ─────────────────────────────────────────────
// lib/core/models/booking_model.dart

enum BookingStatus { pending, confirmed, cancelled, completed, noShow }

class BookingModel {
  final String id;
  final String userId;
  final String userName;
  final String userRollNumber;
  final String facilityId;
  final String facilityName;
  final DateTime bookingDate;
  final String timeSlot;        // "09:00 - 10:00"
  final int durationHours;
  final int playerCount;
  final BookingStatus status;
  final String? purpose;        // "Practice", "Match", "Tournament"
  final String? qrCode;         // booking confirmation QR data
  final DateTime createdAt;
  final DateTime? cancelledAt;
  final String? cancellationReason;

  const BookingModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userRollNumber,
    required this.facilityId,
    required this.facilityName,
    required this.bookingDate,
    required this.timeSlot,
    this.durationHours = 1,
    required this.playerCount,
    this.status = BookingStatus.pending,
    this.purpose,
    this.qrCode,
    required this.createdAt,
    this.cancelledAt,
    this.cancellationReason,
  });

  factory BookingModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return BookingModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? '',
      userRollNumber: data['userRollNumber'] ?? '',
      facilityId: data['facilityId'] ?? '',
      facilityName: data['facilityName'] ?? '',
      bookingDate: (data['bookingDate'] as Timestamp).toDate(),
      timeSlot: data['timeSlot'] ?? '',
      durationHours: data['durationHours'] ?? 1,
      playerCount: data['playerCount'] ?? 1,
      status: BookingStatus.values.firstWhere(
        (s) => s.name == data['status'],
        orElse: () => BookingStatus.pending,
      ),
      purpose: data['purpose'],
      qrCode: data['qrCode'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      cancelledAt: data['cancelledAt'] != null
          ? (data['cancelledAt'] as Timestamp).toDate()
          : null,
      cancellationReason: data['cancellationReason'],
    );
  }

  Map<String, dynamic> toFirestore() => {
        'userId': userId,
        'userName': userName,
        'userRollNumber': userRollNumber,
        'facilityId': facilityId,
        'facilityName': facilityName,
        'bookingDate': Timestamp.fromDate(bookingDate),
        'timeSlot': timeSlot,
        'durationHours': durationHours,
        'playerCount': playerCount,
        'status': status.name,
        'purpose': purpose,
        'qrCode': qrCode,
        'createdAt': Timestamp.fromDate(createdAt),
        'cancelledAt':
            cancelledAt != null ? Timestamp.fromDate(cancelledAt!) : null,
        'cancellationReason': cancellationReason,
      };

  BookingModel copyWith({BookingStatus? status, String? cancellationReason}) {
    return BookingModel(
      id: id,
      userId: userId,
      userName: userName,
      userRollNumber: userRollNumber,
      facilityId: facilityId,
      facilityName: facilityName,
      bookingDate: bookingDate,
      timeSlot: timeSlot,
      durationHours: durationHours,
      playerCount: playerCount,
      status: status ?? this.status,
      purpose: purpose,
      qrCode: qrCode,
      createdAt: createdAt,
      cancelledAt: status == BookingStatus.cancelled ? DateTime.now() : cancelledAt,
      cancellationReason: cancellationReason ?? this.cancellationReason,
    );
  }

  Color get statusColor {
    switch (status) {
      case BookingStatus.pending:
        return const Color(0xFFF39C12);
      case BookingStatus.confirmed:
        return const Color(0xFF2ECC71);
      case BookingStatus.cancelled:
        return const Color(0xFFE74C3C);
      case BookingStatus.completed:
        return const Color(0xFF3498DB);
      case BookingStatus.noShow:
        return const Color(0xFF95A5A6);
    }
  }
}

// ─────────────────────────────────────────────
// lib/core/models/time_slot_model.dart

class TimeSlot {
  final String label;   // "06:00 - 07:00"
  final String start;   // "06:00"
  final String end;     // "07:00"
  final bool isAvailable;
  final bool isBooked;
  final String? bookedBy;

  const TimeSlot({
    required this.label,
    required this.start,
    required this.end,
    this.isAvailable = true,
    this.isBooked = false,
    this.bookedBy,
  });

  /// Generate slots from 6 AM to 10 PM in 1-hour windows
  static List<TimeSlot> generateDailySlots() {
    final slots = <TimeSlot>[];
    for (int h = 6; h < 22; h++) {
      final startHour = h.toString().padLeft(2, '0');
      final endHour = (h + 1).toString().padLeft(2, '0');
      slots.add(TimeSlot(
        label: '$startHour:00 - $endHour:00',
        start: '$startHour:00',
        end: '$endHour:00',
      ));
    }
    return slots;
  }
}
