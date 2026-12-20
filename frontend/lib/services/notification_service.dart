import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/booking_model.dart';

/// Schedules local appointment reminders.
///
/// Set [enabled] to `false` in tests or environments without notification
/// support so no platform channels are touched.
class NotificationService {
  NotificationService({bool? enabled}) : _enabled = enabled ?? !kIsWeb;

  static const String _channelId = 'appointment_reminders';
  static const String _channelName = 'Appointment Reminders';

  final bool _enabled;
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    if (!_enabled || kIsWeb) return;
    try {
      tz_data.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      if (defaultTargetPlatform == TargetPlatform.android) {
        final android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        if (await android?.areNotificationsEnabled() == false) {
          await android?.requestNotificationsPermission();
        }
      }
    } catch (_) {
      // Notifications are optional; the rest of the app still works.
    }
  }

  Future<void> scheduleBookingReminder(
    Booking booking, {
    required int minutesBefore,
  }) async {
    if (!_enabled || kIsWeb) return;
    final slot = booking.slot;
    if (slot == null) return;

    final start = DateTime.tryParse('${slot.date}T${slot.startTime}:00');
    if (start == null) return;
    final scheduled = tz.TZDateTime(
      tz.local,
      start.year,
      start.month,
      start.day,
      start.hour,
      start.minute,
    ).subtract(Duration(minutes: minutesBefore));
    if (!scheduled.isAfter(tz.TZDateTime.now(tz.local))) return;

    final orgName = slot.organization?.name ?? 'your business';
    final title = slot.isOnline
        ? 'Online Session Starting Soon'
        : 'Upcoming Appointment';
    final body = slot.isOnline
        ? 'Your video session with $orgName starts at ${slot.startTime}. '
              'Open BookMySlot to join.'
        : 'Reminder: Appointment at $orgName at ${slot.startTime}. '
              'Have your QR ticket ready.';

    try {
      await _plugin.zonedSchedule(
        id: booking.id,
        title: title,
        body: body,
        scheduledDate: scheduled,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: 'Appointment reminders for your bookings.',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (_) {
      // Reminders are best-effort and must never block a booking.
    }
  }

  Future<void> cancelBookingReminder(int bookingId) async {
    if (!_enabled || kIsWeb) return;
    try {
      await _plugin.cancel(id: bookingId);
    } catch (_) {
      // The booking is already cancelled; a missing notification is harmless.
    }
  }
}
