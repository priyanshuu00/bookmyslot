import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/booking_model.dart';

/// Shows instant booking notifications and schedules local reminders.
///
/// Set [enabled] to `false` in tests or environments without notification
/// support so no platform channels are touched.
class NotificationService {
  NotificationService({bool? enabled}) : _enabled = enabled ?? !kIsWeb;

  static const String _channelId = 'bookmyslot_reminders';
  static const String _channelName = 'BookMySlot Reminders';

  static const AndroidNotificationDetails _androidDetails =
      AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: 'Booking confirmations and appointment reminders.',
        importance: Importance.high,
        priority: Priority.high,
      );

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
        await android?.createNotificationChannel(
          const AndroidNotificationChannel(
            _channelId,
            _channelName,
            description: 'Booking confirmations and appointment reminders.',
            importance: Importance.high,
          ),
        );
        final granted = await android?.requestNotificationsPermission();
        debugPrint('BookMySlot notifications permission granted: $granted');
      }
    } catch (error) {
      // Notifications are optional; the rest of the app still works.
      debugPrint('BookMySlot notifications init failed: $error');
    }
  }

  /// Heads-up confirmation shown right after a booking is created.
  Future<void> showBookingConfirmed(Booking booking) async {
    if (!_enabled || kIsWeb) return;
    final slot = booking.slot;
    if (slot == null) {
      debugPrint('Booking #${booking.id} confirmed without slot details.');
      return;
    }
    final orgName = slot.organization?.name ?? 'BookMySlot';
    final suffix = slot.isOnline ? ' (Online Video)' : '';
    try {
      await _plugin.show(
        id: booking.id,
        title: 'Booking Confirmed',
        body: '$orgName — ${slot.date} at ${slot.startTime}$suffix',
        notificationDetails: const NotificationDetails(
          android: _androidDetails,
        ),
      );
      debugPrint('Showed booking confirmed notification for #${booking.id}.');
    } catch (error) {
      debugPrint('Booking confirmed notification failed: $error');
    }
  }

  /// Heads-up notification shown right after a booking is cancelled.
  Future<void> showBookingCancelled(int bookingId) async {
    if (!_enabled || kIsWeb) return;
    try {
      await _plugin.show(
        id: bookingId,
        title: 'Booking Cancelled',
        body: 'Your appointment #$bookingId has been cancelled.',
        notificationDetails: const NotificationDetails(
          android: _androidDetails,
        ),
      );
      debugPrint('Showed booking cancelled notification for #$bookingId.');
    } catch (error) {
      debugPrint('Booking cancelled notification failed: $error');
    }
  }

  Future<void> scheduleBookingReminder(
    Booking booking, {
    required int minutesBefore,
  }) async {
    if (!_enabled || kIsWeb) return;
    final slot = booking.slot;
    if (slot == null) {
      debugPrint('Reminder skipped for booking #${booking.id}: no slot.');
      return;
    }

    final start = DateTime.tryParse('${slot.date}T${slot.startTime}:00');
    if (start == null) {
      debugPrint(
        'Reminder skipped for booking #${booking.id}: '
        'invalid slot time "${slot.date} ${slot.startTime}".',
      );
      return;
    }
    final scheduled = tz.TZDateTime(
      tz.local,
      start.year,
      start.month,
      start.day,
      start.hour,
      start.minute,
    ).subtract(Duration(minutes: minutesBefore));
    if (!scheduled.isAfter(tz.TZDateTime.now(tz.local))) {
      debugPrint(
        'Reminder skipped for booking #${booking.id}: '
        '$scheduled is in the past.',
      );
      return;
    }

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
          android: _androidDetails,
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
      debugPrint(
        'Scheduled reminder for booking #${booking.id} at $scheduled '
        '($minutesBefore minutes before ${slot.startTime}).',
      );
    } catch (error) {
      debugPrint(
        'Scheduling reminder for booking #${booking.id} failed: $error',
      );
    }
  }

  Future<void> cancelBookingReminder(int bookingId) async {
    if (!_enabled || kIsWeb) return;
    try {
      await _plugin.cancel(id: bookingId);
      debugPrint('Cancelled reminder for booking #$bookingId.');
    } catch (error) {
      // The booking is already cancelled; a missing notification is harmless.
      debugPrint('Cancelling reminder for booking #$bookingId failed: $error');
    }
  }
}
