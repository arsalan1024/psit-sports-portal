// lib/core/services/notification_service.dart

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../models/models.dart';

class NotificationService {
  static final _localNotif = FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotif.initialize(settings);

    // FCM setup
    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    FirebaseMessaging.onMessage.listen((message) {
      final notification = message.notification;
      if (notification != null) {
        showLocalNotification(
          title: notification.title ?? 'PSIT Sports',
          body: notification.body ?? '',
          payload: message.data.toString(),
        );
      }
    });
  }

  static Future<void> showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'psit_sports_channel',
      'PSIT Sports Portal',
      channelDescription: 'Notifications for sports bookings',
      importance: Importance.high,
      priority: Priority.high,
      color: Color(0xFF1A3C6E),
    );
    const iosDetails = DarwinNotificationDetails();
    const details =
        NotificationDetails(android: androidDetails, iOS: iosDetails);

    await _localNotif.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
      payload: payload,
    );
  }

  static Future<void> scheduleBookingReminder(BookingModel booking) async {
    final reminderTime =
        booking.bookingDate.subtract(const Duration(hours: 1));

    if (reminderTime.isBefore(DateTime.now())) return;

    const androidDetails = AndroidNotificationDetails(
      'psit_sports_reminder',
      'Booking Reminders',
      channelDescription: 'Upcoming booking reminders',
      importance: Importance.high,
      priority: Priority.high,
    );
    const details = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );

    await _localNotif.schedule(
      booking.id.hashCode,
      '⏰ Upcoming Booking Reminder',
      '${booking.facilityName} at ${booking.timeSlot} in 1 hour',
      reminderTime,
      details,
    );
  }

  static Future<String?> getFCMToken() async {
    return await FirebaseMessaging.instance.getToken();
  }
}
