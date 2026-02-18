// lib/features/notifications/presentation/pages/notifications_page.dart

import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  static const _notifications = [
    _Notif(
        icon: Icons.check_circle,
        color: AppTheme.successColor,
        title: 'Booking Confirmed',
        body: 'Your cricket ground booking for tomorrow 9:00-10:00 AM is confirmed.',
        time: '2 mins ago'),
    _Notif(
        icon: Icons.notifications_active,
        color: AppTheme.warningColor,
        title: 'Upcoming Booking Reminder',
        body: 'You have a Badminton Court booking in 1 hour.',
        time: '1 hr ago'),
    _Notif(
        icon: Icons.info_outline,
        color: AppTheme.primaryColor,
        title: 'Facility Maintenance',
        body: 'Swimming Pool will be closed for maintenance on 22nd Feb.',
        time: '3 hrs ago'),
    _Notif(
        icon: Icons.cancel_outlined,
        color: AppTheme.errorColor,
        title: 'Booking Cancelled',
        body: 'Your basketball court booking for 18th Feb has been cancelled.',
        time: 'Yesterday'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfaceColor,
      appBar: AppBar(
        title: const Text('Notifications'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        actions: [
          TextButton(
            onPressed: () {},
            child: const Text('Clear All',
                style: TextStyle(color: Colors.white70, fontSize: 13)),
          ),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _notifications.length,
        itemBuilder: (_, i) {
          final n = _notifications[i];
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: n.color.withOpacity(0.15),
                child: Icon(n.icon, color: n.color, size: 22),
              ),
              title: Text(n.title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 14)),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 2),
                  Text(n.body, style: const TextStyle(fontSize: 12)),
                  const SizedBox(height: 4),
                  Text(n.time,
                      style: TextStyle(
                          fontSize: 11, color: Colors.grey.shade500)),
                ],
              ),
              isThreeLine: true,
            ),
          );
        },
      ),
    );
  }
}

class _Notif {
  final IconData icon;
  final Color color;
  final String title;
  final String body;
  final String time;

  const _Notif(
      {required this.icon,
      required this.color,
      required this.title,
      required this.body,
      required this.time});
}
