import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:frontend/models/analytics_model.dart';
import 'package:frontend/models/booking_model.dart';
import 'package:frontend/models/organization_model.dart';
import 'package:frontend/models/slot_model.dart';
import 'package:frontend/models/user_model.dart';
import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/providers/booking_provider.dart';
import 'package:frontend/providers/notification_provider.dart';
import 'package:frontend/providers/organization_provider.dart';
import 'package:frontend/providers/slot_provider.dart';
import 'package:frontend/providers/theme_provider.dart';
import 'package:frontend/services/notification_service.dart';

import 'fake_backend.dart';

void main() {
  group('API providers', () {
    late FakeBackend backend;
    late AuthProvider auth;
    late SlotProvider slots;
    late BookingProvider bookings;
    late OrganizationProvider organizations;

    setUp(() {
      backend = FakeBackend();
      SharedPreferences.setMockInitialValues({});
      final api = testApiClient(backend);
      auth = AuthProvider(api);
      slots = SlotProvider(api);
      bookings = BookingProvider(api, slots);
      organizations = OrganizationProvider(api, auth);
    });

    test('ThemeProvider persists light, dark, and system modes', () async {
      FlutterSecureStorage.setMockInitialValues({});
      final theme = ThemeProvider();
      await theme.load();
      expect(theme.mode, ThemeMode.light);

      await theme.setMode(ThemeMode.dark);
      expect(theme.mode, ThemeMode.dark);

      final restored = ThemeProvider();
      await restored.load();
      expect(restored.mode, ThemeMode.dark);

      await restored.setMode(ThemeMode.light);
      expect(restored.mode, ThemeMode.light);

      await restored.setMode(ThemeMode.system);
      expect(restored.mode, ThemeMode.system);

      expect(restored.use24HourFormat, isFalse);
      await restored.setUse24HourFormat(true);
      final formatRestored = ThemeProvider();
      await formatRestored.load();
      expect(formatRestored.use24HourFormat, isTrue);
      await formatRestored.setUse24HourFormat(false);
      expect(formatRestored.use24HourFormat, isFalse);
    });

    test('updateProfile and changePassword update auth and backend', () async {
      await auth.login('aarav@example.com', 'password123');

      final updated = await auth.updateProfile(name: 'Aarav Sharma Jr');
      expect(updated.name, 'Aarav Sharma Jr');
      expect(auth.user?.name, 'Aarav Sharma Jr');
      expect(backend.users.first['name'], 'Aarav Sharma Jr');
      expect(
        backend.requests.any(
          (r) => r.startsWith('PATCH') && r.contains('/api/auth/me'),
        ),
        isTrue,
      );

      await expectLater(
        auth.changePassword(
          currentPassword: 'wrong-password',
          newPassword: 'newsecret1',
        ),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('Current password is incorrect'),
          ),
        ),
      );
      expect(auth.isLoggedIn, isTrue);
      expect(await testApiClientKeepingStorage(backend).readToken(), isNotNull);

      await auth.changePassword(
        currentPassword: 'password123',
        newPassword: 'newsecret1',
      );
      expect(backend.users.first['password'], 'newsecret1');
      expect(
        backend.requests.any(
          (r) =>
              r.startsWith('POST') && r.contains('/api/auth/change-password'),
        ),
        isTrue,
      );
    });

    test('login stores token for USER/ADMIN and logout clears it', () async {
      await expectLater(
        auth.login('aarav@example.com', 'wrong'),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('Invalid email or password'),
          ),
        ),
      );

      final user = await auth.login('aarav@example.com', 'password123');
      expect(user.role, UserRole.user);
      expect(auth.isAdmin, isFalse);
      expect(await slotsApiToken(backend), isNotEmpty);

      await auth.logout();
      expect(auth.isLoggedIn, isFalse);

      final admin = await auth.login('admin@bookmyslot.com', 'admin123');
      expect(admin.role, UserRole.admin);
      expect(auth.isAdmin, isTrue);
    });

    test('register requires OTP verification then signs in', () async {
      await expectLater(
        auth.register('Copy Cat', 'aarav@example.com', 'password123'),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('Email already registered'),
          ),
        ),
      );

      await expectLater(
        auth.register('A', 'bad-email', '123'),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            allOf(contains('name:'), contains('email:'), contains('password:')),
          ),
        ),
      );

      final needsVerification = await auth.register(
        'New Person',
        'New@Example.com',
        'secret1',
      );
      expect(needsVerification, isTrue);
      expect(auth.pendingEmail, 'new@example.com');
      expect(auth.user, isNull);
      expect(await slotsApiToken(backend), isNull);

      await auth.resendOtp(email: 'new@example.com');
      expect(
        backend.requests.any((r) => r.contains('/api/auth/resend-otp')),
        isTrue,
      );

      await expectLater(
        auth.login('new@example.com', 'secret1'),
        throwsA(
          isA<EmailVerificationRequired>().having(
            (e) => e.email,
            'email',
            'new@example.com',
          ),
        ),
      );
      expect(auth.isLoggedIn, isFalse);

      await expectLater(
        auth.verifyEmail(email: 'new@example.com', code: '000000'),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('Invalid verification code'),
          ),
        ),
      );

      final user = await auth.verifyEmail(
        email: 'new@example.com',
        code: FakeBackend.validOtp,
      );
      expect(user.role, UserRole.user);
      expect(user.email, 'new@example.com');
      expect(auth.user?.id, user.id);
      expect(auth.pendingEmail, isNull);
      expect(await slotsApiToken(backend), isNotEmpty);

      await auth.logout();
      final loggedIn = await auth.login('new@example.com', 'secret1');
      expect(loggedIn.id, user.id);
    });

    test(
      'forgotPassword sends a reset code and resetPassword changes it',
      () async {
        await auth.forgotPassword(email: 'nobody@example.com');
        expect(
          backend.requests.any((r) => r.contains('/api/auth/forgot-password')),
          isTrue,
        );

        await auth.forgotPassword(email: 'aarav@example.com');
        await expectLater(
          auth.resetPassword(
            email: 'aarav@example.com',
            code: '000000',
            newPassword: 'newpass1',
          ),
          throwsA(
            isA<Exception>().having(
              (e) => e.toString(),
              'message',
              contains('Invalid reset code'),
            ),
          ),
        );

        await auth.resetPassword(
          email: 'aarav@example.com',
          code: FakeBackend.validOtp,
          newPassword: 'newpass1',
        );
        await expectLater(
          auth.login('aarav@example.com', 'password123'),
          throwsA(isA<Exception>()),
        );
        final user = await auth.login('aarav@example.com', 'newpass1');
        expect(user.email, 'aarav@example.com');
      },
    );

    test(
      'slots fetch sends status=ALL by default and filters when asked',
      () async {
        await auth.login('aarav@example.com', 'password123');

        final all = await slots.fetchSlots();
        expect(all.length, 4);
        expect(all.any((slot) => slot.status == SlotStatus.booked), isTrue);
        expect(
          backend.requests.any(
            (r) => r.contains('/api/slots') && r.contains('status=ALL'),
          ),
          isTrue,
        );

        final available = await slots.fetchSlots(status: SlotStatus.available);
        expect(
          available.every((slot) => slot.status == SlotStatus.available),
          isTrue,
        );
        expect(
          backend.requests.any((r) => r.contains('status=AVAILABLE')),
          isTrue,
        );
      },
    );

    test(
      'fetchRecommendations ranks available slots and refreshes on booking',
      () async {
        await auth.login('aarav@example.com', 'password123');

        final recs = await slots.fetchRecommendations();
        expect(recs.length, 2);
        expect(slots.recommendations.length, 2);
        expect(slots.isLoadingRecommendations, isFalse);
        expect(slots.preferredTimeBucket, 'MORNING');
        expect(
          recs.every((r) => r.slot.status == SlotStatus.available),
          isTrue,
        );
        expect(recs.first.slot.id, 1);
        expect(recs.first.reason, 'Matches your usual morning preference');
        expect(
          backend.requests.any(
            (r) =>
                r.contains('/api/recommendations/slots') &&
                r.contains('limit=5'),
          ),
          isTrue,
        );

        final booking = await bookings.createBooking(slotId: 1);
        expect(slots.recommendations.any((r) => r.slot.id == 1), isFalse);

        await bookings.cancelBooking(booking.id);
        expect(slots.recommendations.any((r) => r.slot.id == 1), isTrue);
      },
    );

    test('booking flips slot to BOOKED and blocks edit/delete', () async {
      await auth.login('admin@bookmyslot.com', 'admin123');

      final booking = await bookings.createBooking(slotId: 1);
      expect(booking.status, BookingStatus.confirmed);
      expect(slots.findById(1)!.status, SlotStatus.booked);
      expect(slots.findById(1)!.hasBookings, isTrue);

      await expectLater(
        bookings.createBooking(slotId: 1),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('Slot is already booked'),
          ),
        ),
      );
      await expectLater(
        slots.updateSlot(1, startTime: '09:30'),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('Cannot update a booked slot'),
          ),
        ),
      );
      await expectLater(
        slots.deleteSlot(1),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('Cannot delete a slot with existing bookings'),
          ),
        ),
      );
    });

    test('cancel frees the slot but keeps hasBookings and history', () async {
      await auth.login('aarav@example.com', 'password123');

      final booking = await bookings.createBooking(slotId: 1);
      final cancelled = await bookings.cancelBooking(booking.id);
      expect(cancelled.status, BookingStatus.cancelled);
      expect(slots.findById(1)!.status, SlotStatus.available);
      expect(slots.findById(1)!.hasBookings, isTrue);

      final upcoming = await bookings.fetchMyBookings(filter: 'upcoming');
      expect(upcoming.any((b) => b.id == booking.id), isFalse);
      expect(
        upcoming.every(
          (b) => b.status == BookingStatus.confirmed && b.slot != null,
        ),
        isTrue,
      );

      final history = await bookings.fetchMyBookings(filter: 'history');
      expect(history.any((b) => b.id == booking.id), isTrue);
    });

    test('booking schedules a local reminder and cancel clears it', () async {
      await auth.login('aarav@example.com', 'password123');
      final notifications = _RecordingNotificationService();
      final preferences = NotificationProvider(
        testApiClientKeepingStorage(backend),
        auth,
      );
      await preferences.load();
      final reminders = BookingProvider(
        testApiClientKeepingStorage(backend),
        slots,
        notificationService: notifications,
        notificationProvider: preferences,
      );

      final booking = await reminders.createBooking(slotId: 1);
      expect(notifications.confirmed, [booking.id]);
      expect(notifications.scheduled, hasLength(1));
      expect(notifications.scheduled.single.booking.id, booking.id);
      expect(notifications.scheduled.single.minutesBefore, 15);

      await reminders.cancelBooking(booking.id);
      expect(notifications.cancelled, [booking.id]);
      expect(notifications.cancelledShown, [booking.id]);
    });

    test(
      'reschedule swaps slot, increments count, and refreshes reminder',
      () async {
        await auth.login('aarav@example.com', 'password123');
        final notifications = _RecordingNotificationService();
        final preferences = NotificationProvider(
          testApiClientKeepingStorage(backend),
          auth,
        );
        await preferences.load();
        final reminders = BookingProvider(
          testApiClientKeepingStorage(backend),
          slots,
          notificationService: notifications,
          notificationProvider: preferences,
        );

        await reminders.fetchMyBookings(filter: 'upcoming');
        final rescheduled = await reminders.rescheduleBooking(
          bookingId: 1,
          newSlotId: 1,
        );

        expect(rescheduled.slotId, 1);
        expect(rescheduled.slot?.id, 1);
        expect(rescheduled.rescheduledCount, 1);
        final stored = reminders.bookings.firstWhere((b) => b.id == 1);
        expect(stored.slotId, 1);
        expect(stored.rescheduledCount, 1);
        expect(notifications.cancelled, [1]);
        expect(notifications.scheduled, hasLength(1));
        expect(notifications.scheduled.single.booking.id, 1);
        expect(notifications.scheduled.single.booking.slotId, 1);
        expect(notifications.scheduled.single.minutesBefore, 15);
        expect(slots.findById(2)!.status, SlotStatus.available);
        expect(slots.findById(1)!.status, SlotStatus.booked);
        expect(
          backend.requests.any(
            (r) =>
                r.startsWith('PATCH') &&
                r.contains('/api/bookings/1/reschedule'),
          ),
          isTrue,
        );
      },
    );

    test('reschedule is rejected after the 2-reschedule limit', () async {
      await auth.login('aarav@example.com', 'password123');

      final first = await bookings.rescheduleBooking(
        bookingId: 1,
        newSlotId: 1,
      );
      expect(first.rescheduledCount, 1);
      final second = await bookings.rescheduleBooking(
        bookingId: 1,
        newSlotId: 3,
      );
      expect(second.slotId, 3);
      expect(second.rescheduledCount, 2);

      await expectLater(
        bookings.rescheduleBooking(bookingId: 1, newSlotId: 2),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('maximum of 2 reschedules'),
          ),
        ),
      );
      expect(
        backend.bookings.firstWhere((b) => b['id'] == 1)['rescheduledCount'],
        2,
      );
    });

    test('local reminders disabled skips scheduling', () async {
      await auth.login('aarav@example.com', 'password123');
      final notifications = _RecordingNotificationService();
      final preferences = NotificationProvider(
        testApiClientKeepingStorage(backend),
        auth,
      );
      await preferences.load();
      await preferences.setLocalRemindersEnabled(false);
      final reminders = BookingProvider(
        testApiClientKeepingStorage(backend),
        slots,
        notificationService: notifications,
        notificationProvider: preferences,
      );

      final booking = await reminders.createBooking(slotId: 1);
      expect(notifications.confirmed, isEmpty);
      expect(notifications.scheduled, isEmpty);

      await reminders.cancelBooking(booking.id);
      expect(notifications.cancelled, [booking.id]);
      expect(notifications.cancelledShown, isEmpty);

      final restored = NotificationProvider(
        testApiClientKeepingStorage(backend),
        auth,
      );
      await restored.load();
      expect(restored.localRemindersEnabled, isFalse);
    });

    test('email notification preference syncs backend and auth user', () async {
      final user = await auth.login('aarav@example.com', 'password123');
      expect(user.emailNotifications, isTrue);
      final preferences = NotificationProvider(
        testApiClientKeepingStorage(backend),
        auth,
      );

      await preferences.updateEmailNotifications(false);
      expect(auth.user?.emailNotifications, isFalse);
      expect(backend.users.first['emailNotifications'], isFalse);
      expect(
        backend.requests.any(
          (r) => r.startsWith('PATCH') && r.contains('/api/auth/preferences'),
        ),
        isTrue,
      );
      final me = await testApiClientKeepingStorage(backend).dio
          .get('/api/auth/me');
      expect((me.data as Map)['emailNotifications'], isFalse);

      await preferences.updateEmailNotifications(true);
      expect(auth.user?.emailNotifications, isTrue);
    });

    test('slot validation and server errors surface clean messages', () async {
      await auth.login('admin@bookmyslot.com', 'admin123');

      await expectLater(
        slots.createSlot(
          date: '20-12-2026',
          startTime: '09:00',
          endTime: '10:00',
        ),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('Date must be YYYY-MM-DD'),
          ),
        ),
      );
      await expectLater(
        slots.createSlot(
          date: '2030-01-15',
          startTime: '9:00',
          endTime: '10:00',
        ),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('Time must be HH:MM'),
          ),
        ),
      );
      await expectLater(
        slots.createSlot(
          date: '2030-01-15',
          startTime: '10:00',
          endTime: '10:00',
        ),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('endTime must be after startTime'),
          ),
        ),
      );

      final created = await slots.createSlot(
        date: '2030-01-15',
        startTime: '09:00',
        endTime: '10:00',
      );
      await expectLater(
        slots.updateSlot(created.id, endTime: '08:00'),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('endTime must be after startTime'),
          ),
        ),
      );

      await slots.deleteSlot(created.id);
      expect(slots.findById(created.id), isNull);
    });

    test('admin creates and updates online slot modes', () async {
      await auth.login('admin@bookmyslot.com', 'admin123');

      final created = await slots.createSlot(
        date: '2030-01-15',
        startTime: '09:00',
        endTime: '10:00',
        mode: 'ONLINE',
      );
      expect(created.mode, 'ONLINE');
      expect(created.isOnline, isTrue);

      final updated = await slots.updateSlot(created.id, mode: 'IN_PERSON');
      expect(updated.mode, 'IN_PERSON');
      expect(updated.isOnline, isFalse);
    });

    test(
      'meeting access is time-gated and join checks the customer in',
      () async {
        await auth.login('aarav@example.com', 'password123');
        backend.slots.firstWhere((s) => s['id'] == 2)['mode'] = 'ONLINE';
        final now = DateTime.now().toUtc();
        backend.setMeetingWindow(
          1,
          unlockAt: now.add(const Duration(minutes: 2)),
          expiresAt: now.add(const Duration(hours: 1)),
        );

        final locked = await bookings.fetchMeetingAccess(1);
        expect(locked.unlocked, isFalse);
        expect(locked.status, 'LOCKED');
        expect(locked.meetingUrl, isNull);
        expect(locked.unlocksInSeconds, greaterThan(0));
        expect(locked.message, contains('unlocks'));

        await expectLater(
          bookings.joinMeeting(1),
          throwsA(
            isA<Exception>().having(
              (e) => e.toString(),
              'message',
              contains('Meeting link is not available right now'),
            ),
          ),
        );

        backend.setMeetingWindow(
          1,
          unlockAt: now.subtract(const Duration(minutes: 1)),
          expiresAt: now.add(const Duration(hours: 1)),
        );
        final unlocked = await bookings.fetchMeetingAccess(1);
        expect(unlocked.unlocked, isTrue);
        expect(unlocked.status, 'UNLOCKED');
        expect(unlocked.unlocksInSeconds, 0);
        expect(unlocked.meetingUrl, contains('meet.jit.si'));

        await bookings.fetchMyBookings(filter: 'upcoming');
        expect(
          bookings.bookings.firstWhere((b) => b.id == 1).status,
          BookingStatus.confirmed,
        );
        final url = await bookings.joinMeeting(1);
        expect(url, unlocked.meetingUrl);
        expect(
          bookings.bookings.firstWhere((b) => b.id == 1).status,
          BookingStatus.checkedIn,
        );
        expect(backend.bookings.first['status'], 'CHECKED_IN');

        backend.setMeetingWindow(
          1,
          unlockAt: now.subtract(const Duration(hours: 2)),
          expiresAt: now.subtract(const Duration(hours: 1)),
        );
        final expired = await bookings.fetchMeetingAccess(1);
        expect(expired.unlocked, isFalse);
        expect(expired.status, 'EXPIRED');
        expect(expired.meetingUrl, isNull);
      },
    );

    test('organization owner admin can access an online meeting', () async {
      await auth.login('admin@bookmyslot.com', 'admin123');
      backend.slots.firstWhere((s) => s['id'] == 2)['mode'] = 'ONLINE';
      final now = DateTime.now().toUtc();
      backend.setMeetingWindow(
        1,
        unlockAt: now.subtract(const Duration(minutes: 1)),
        expiresAt: now.add(const Duration(hours: 1)),
      );

      final access = await bookings.fetchMeetingAccess(1);
      expect(access.unlocked, isTrue);
      expect(access.meetingUrl, contains('meet.jit.si'));

      final url = await bookings.joinMeeting(1);
      expect(url, access.meetingUrl);
      expect(backend.bookings.first['status'], 'CONFIRMED');
    });

    test(
      'admin can cancel any booking; users get 403 on admin routes',
      () async {
        await auth.login('aarav@example.com', 'password123');

        await expectLater(
          bookings.cancelBooking(3),
          throwsA(
            isA<Exception>().having(
              (e) => e.toString(),
              'message',
              contains('You can only cancel your own bookings'),
            ),
          ),
        );
        await expectLater(
          bookings.fetchAllBookings(),
          throwsA(
            isA<Exception>().having(
              (e) => e.toString(),
              'message',
              contains('Admin access required'),
            ),
          ),
        );

        await auth.logout();
        await auth.login('admin@bookmyslot.com', 'admin123');
        final cancelled = await bookings.cancelBooking(3);
        expect(cancelled.status, BookingStatus.cancelled);

        await slots.fetchSlots();
        expect(slots.findById(4)!.status, SlotStatus.available);
        expect(slots.findById(4)!.hasBookings, isTrue);

        final all = await bookings.fetchAllBookings();
        expect(all.length, 3);
        expect(all.every((booking) => booking.user != null), isTrue);
      },
    );

    test(
      'fetchBookingQr, checkInByQr, duplicate 409, and fetchCheckIns',
      () async {
        await auth.login('aarav@example.com', 'password123');

        final token = await bookings.fetchBookingQr(1);
        expect(token, 'qr-1');
        expect(
          backend.requests.any((r) => r.contains('/api/bookings/1/qr')),
          isTrue,
        );

        await expectLater(
          bookings.fetchBookingQr(3),
          throwsA(
            isA<Exception>().having(
              (e) => e.toString(),
              'message',
              contains('You can only view your own bookings'),
            ),
          ),
        );

        final upcoming = await bookings.fetchMyBookings(filter: 'upcoming');
        expect(upcoming.first.qrToken, 'qr-1');

        await auth.logout();
        await auth.login('admin@bookmyslot.com', 'admin123');

        final checkedIn = await bookings.checkInByQr(token!);
        expect(checkedIn.status, BookingStatus.checkedIn);
        expect(checkedIn.checkedInAt, isNotNull);
        expect(checkedIn.user?.name, 'Aarav Sharma');
        expect(checkedIn.slot?.startTime, '11:00');
        expect(backend.bookings.first['status'], 'CHECKED_IN');

        await expectLater(
          bookings.checkInByQr(token),
          throwsA(
            isA<Exception>().having(
              (e) => e.toString(),
              'message',
              contains('Customer is already checked in'),
            ),
          ),
        );
        await expectLater(
          bookings.checkInByQr('missing-token'),
          throwsA(
            isA<Exception>().having(
              (e) => e.toString(),
              'message',
              contains('Invalid QR code'),
            ),
          ),
        );

        final checkIns = await bookings.fetchCheckIns();
        expect(checkIns.map((b) => b.id), contains(1));
        expect(checkIns.first.status, BookingStatus.checkedIn);
        expect(
          backend.requests.any((r) => r.contains('/api/admin/check-ins')),
          isTrue,
        );
      },
    );

    test('booking parses QR fields and new lifecycle statuses', () {
      final booking = Booking.fromJson({
        'id': 9,
        'userId': 1,
        'slotId': 2,
        'status': 'NO_SHOW',
        'createdAt': '2026-12-18T10:00:00.000Z',
        'qrToken': 'abc',
        'checkedInAt': '2026-12-18T10:05:00.000Z',
        'completedAt': '2026-12-18T10:30:00.000Z',
        'noShowAt': '2026-12-18T11:00:00.000Z',
      });
      expect(booking.status, BookingStatus.noShow);
      expect(booking.qrToken, 'abc');
      expect(booking.checkedInAt, isNotNull);
      expect(booking.completedAt, isNotNull);
      expect(booking.noShowAt, isNotNull);
      expect(BookingStatus.fromApi('CHECKED_IN'), BookingStatus.checkedIn);
      expect(BookingStatus.fromApi('COMPLETED'), BookingStatus.completed);
    });

    test('admin updates booking status with lifecycle validation', () async {
      await auth.login('admin@bookmyslot.com', 'admin123');
      await bookings.checkInByQr('qr-1');

      await expectLater(
        bookings.updateBookingStatus(1, 'NO_SHOW'),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('Checked-in bookings can only be completed'),
          ),
        ),
      );

      final completed = await bookings.updateBookingStatus(1, 'COMPLETED');
      expect(completed.status, BookingStatus.completed);
      expect(completed.completedAt, isNotNull);
      expect(backend.bookings.first['status'], 'COMPLETED');
      expect(
        backend.requests.any(
          (r) =>
              r.contains('PATCH') && r.contains('/api/admin/bookings/1/status'),
        ),
        isTrue,
      );

      await expectLater(
        bookings.updateBookingStatus(1, 'NO_SHOW'),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('Booking status cannot be changed once finalized'),
          ),
        ),
      );

      final noShow = await bookings.updateBookingStatus(3, 'NO_SHOW');
      expect(noShow.status, BookingStatus.noShow);
      expect(noShow.noShowAt, isNotNull);

      await expectLater(
        bookings.updateBookingStatus(999, 'COMPLETED'),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('Booking not found'),
          ),
        ),
      );
    });

    test(
      'admin analytics, no-shows, and customer history report stats',
      () async {
        final now = DateTime.now().toUtc();
        String at(int minutesAgo) =>
            now.subtract(Duration(minutes: minutesAgo)).toIso8601String();
        for (final item in [
          (10, 1, 30),
          (11, 1, 20),
          (12, 3, 15),
          (13, 3, 10),
          (14, 3, 5),
        ]) {
          backend.bookings.add({
            'id': item.$1,
            'userId': item.$2,
            'slotId': 1,
            'status': 'NO_SHOW',
            'qrToken': 'qr-${item.$1}',
            'noShowAt': at(item.$3),
            'createdAt': at(item.$3),
          });
        }
        backend.bookings.add({
          'id': 15,
          'userId': 1,
          'slotId': 3,
          'status': 'COMPLETED',
          'qrToken': 'qr-15',
          'completedAt': at(50),
          'createdAt': at(60),
        });

        await auth.login('admin@bookmyslot.com', 'admin123');

        final analytics = await bookings.fetchAdminAnalytics();
        expect(analytics.totalAppointments, 9);
        expect(analytics.confirmed, 2);
        expect(analytics.completed, 1);
        expect(analytics.cancelled, 1);
        expect(analytics.noShows, 5);
        expect(analytics.attendanceRate, closeTo(11.11, 0.001));
        expect(analytics.noShowRate, closeTo(55.56, 0.001));
        expect(analytics.popularTimes.first.startTime, '09:00');
        expect(analytics.popularTimes.first.count, 5);
        expect(analytics.flaggedCustomersCount, 1);
        expect(
          backend.requests.any((r) => r.contains('/api/admin/analytics')),
          isTrue,
        );

        final report = await bookings.fetchNoShows();
        expect(report.warningThreshold, 2);
        expect(report.flagThreshold, 3);
        expect(report.records.length, 5);
        expect(report.customers.map((customer) => customer.name), [
          'Neha Verma',
          'Aarav Sharma',
        ]);
        expect(report.customers.first.noShows, 3);
        expect(report.customers.first.flagStatus, AttendanceFlag.flagged);
        expect(report.customers.last.noShows, 2);
        expect(report.customers.last.flagStatus, AttendanceFlag.warning);

        final history = await bookings.fetchCustomerHistory(1);
        expect(history.name, 'Aarav Sharma');
        expect(history.email, 'aarav@example.com');
        expect(history.totalBookings, 5);
        expect(history.completed, 1);
        expect(history.cancelled, 1);
        expect(history.noShows, 2);
        expect(history.flagStatus, AttendanceFlag.warning);
        expect(history.bookings.length, 5);
        expect(
          history.bookings.every((booking) => booking.slot != null),
          isTrue,
        );
        expect(
          history.bookings.any(
            (booking) => booking.status == BookingStatus.noShow,
          ),
          isTrue,
        );
        expect(
          backend.requests.any(
            (r) => r.contains('/api/admin/customers/1/history'),
          ),
          isTrue,
        );
        await expectLater(
          bookings.fetchCustomerHistory(999),
          throwsA(
            isA<Exception>().having(
              (e) => e.toString(),
              'message',
              contains('Customer not found'),
            ),
          ),
        );
      },
    );

    test('restoreSession restores user and 401 clears the token', () async {
      await auth.login('aarav@example.com', 'password123');

      final restored = AuthProvider(testApiClientKeepingStorage(backend));
      await restored.restoreSession();
      expect(restored.user?.email, 'aarav@example.com');

      // An authenticated request with an expired token signs the user out.
      backend.tokens.clear();
      await expectLater(slots.fetchSlots(), throwsA(isA<Exception>()));
      expect(auth.isLoggedIn, isFalse);

      final invalid = AuthProvider(testApiClientKeepingStorage(backend));
      await invalid.restoreSession();
      expect(invalid.user, isNull);
      expect(await testApiClientKeepingStorage(backend).readToken(), isNull);
    });

    test(
      'organization directory filters by search, category, and city',
      () async {
        await auth.login('aarav@example.com', 'password123');

        final all = await organizations.fetchOrganizations();
        expect(all.length, 3);
        expect(
          all.map((org) => org.name),
          containsAll([
            'City Care Clinic',
            'Glow Salon & Spa',
            'Peak Fitness Studio',
          ]),
        );
        final clinic = await organizations.fetchOrganizations(
          category: 'CLINIC',
        );
        expect(clinic.map((org) => org.id), [1]);
        expect(clinic.single.availableSlotsCount, 2);

        final search = await organizations.fetchOrganizations(query: 'glow');
        expect(search.single.name, 'Glow Salon & Spa');
        expect(search.single.category, OrganizationCategory.salon);

        final city = await organizations.fetchOrganizations(city: 'Pune');
        expect(city.single.id, 2);
        expect(
          backend.requests.any(
            (r) => r.contains('/api/organizations') && r.contains('city=Pune'),
          ),
          isTrue,
        );

        final detail = await organizations.fetchOrganization(3);
        expect(detail.name, 'Peak Fitness Studio');
        expect(detail.category, OrganizationCategory.fitness);
        expect(detail.city, 'Mumbai');
        expect(detail.address, '8 Hill Road');
        expect(
          backend.requests.any((r) => r.contains('/api/organizations/3')),
          isTrue,
        );
      },
    );

    test(
      'creating an organization upgrades USER to ADMIN and allows edits',
      () async {
        await auth.login('aarav@example.com', 'password123');
        expect(auth.isAdmin, isFalse);

        final created = await organizations.createOrganization(
          name: 'Aarav Dental Care',
          category: 'CLINIC',
          description: 'Gentle dental checkups.',
          city: 'Delhi',
          address: '1 Main Road',
          phone: '+91 90000 00000',
        );
        expect(created.name, 'Aarav Dental Care');
        expect(created.category, OrganizationCategory.clinic);
        expect(created.city, 'Delhi');
        expect(auth.isAdmin, isTrue);
        expect(auth.user?.role, UserRole.admin);
        expect(auth.user?.id, 1);
        expect(await slotsApiToken(backend), isNotEmpty);
        expect(organizations.myOrganization?.id, created.id);
        expect(
          backend.requests.any(
            (r) => r.startsWith('POST') && r.contains('/api/organizations'),
          ),
          isTrue,
        );

        final mine = await organizations.fetchMyOrganization();
        expect(mine?.id, created.id);
        expect(mine?.name, 'Aarav Dental Care');

        final updated = await organizations.updateMyOrganization(
          name: 'Aarav Dental Studio',
          category: 'OTHER',
          description: '',
          city: 'Delhi',
          address: '2 Main Road',
          phone: '',
        );
        expect(updated.name, 'Aarav Dental Studio');
        expect(updated.category, OrganizationCategory.other);
        expect(updated.address, '2 Main Road');
        expect(updated.description, isNull);
        expect(updated.phone, isNull);
        expect(organizations.myOrganization?.name, 'Aarav Dental Studio');
        expect(
          backend.requests.any(
            (r) => r.startsWith('PATCH') && r.contains('/api/organizations/me'),
          ),
          isTrue,
        );
      },
    );

    test('slots and recommendations accept tenant filters', () async {
      await auth.login('aarav@example.com', 'password123');
      backend.slots.add({
        'id': 99,
        'organizationId': 2,
        'date': '2030-01-01',
        'startTime': '08:00',
        'endTime': '09:00',
        'status': 'AVAILABLE',
      });

      final orgOneSlots = await slots.fetchSlots(organizationId: 1);
      expect(orgOneSlots.length, 4);
      expect(orgOneSlots.every((slot) => slot.organizationId == 1), isTrue);
      expect(orgOneSlots.any((slot) => slot.id == 99), isFalse);
      expect(
        backend.requests.any(
          (r) => r.contains('/api/slots') && r.contains('organizationId=1'),
        ),
        isTrue,
      );

      final orgTwoRecs = await slots.fetchRecommendations(organizationId: 2);
      expect(orgTwoRecs, isNotEmpty);
      expect(orgTwoRecs.every((rec) => rec.slot.organizationId == 2), isTrue);
      expect(orgTwoRecs.first.slot.id, 99);
      expect(
        backend.requests.any(
          (r) =>
              r.contains('/api/recommendations/slots') &&
              r.contains('organizationId=2'),
        ),
        isTrue,
      );

      final orgTwoSlots = await slots.fetchSlots(
        status: SlotStatus.available,
        organizationId: 2,
      );
      expect(orgTwoSlots.map((slot) => slot.id), [99]);

      await auth.logout();
      await auth.login('admin@bookmyslot.com', 'admin123');
      final mineSlots = await slots.fetchSlots(mine: true);
      expect(mineSlots.length, 4);
      expect(mineSlots.every((slot) => slot.organizationId == 1), isTrue);
      expect(
        backend.requests.any(
          (r) => r.contains('/api/slots') && r.contains('mine=true'),
        ),
        isTrue,
      );
      final myOrg = await organizations.fetchMyOrganization();
      expect(myOrg?.name, 'City Care Clinic');
    });

    test(
      'organization settings update public booking fields and private alerts',
      () async {
        await auth.login('admin@bookmyslot.com', 'admin123');
        await organizations.fetchMyOrganization();

        final workingHours = {
          for (final day in workingDayKeys)
            day: WorkingDayHours(
              enabled: day != 'sun',
              open: day == 'sat' ? '10:00' : '08:30',
              close: day == 'sat' ? '14:00' : '17:30',
            ),
        };

        final updated = await organizations.updateMyOrganization(
          workingHours: workingHours,
          defaultSlotDuration: 45,
          advanceBookingDays: 60,
          cancellationCutoffHours: 12,
          cancellationPolicyNote: '  Please cancel early.  ',
          notifyOnNewBooking: false,
          notifyOnCancellation: false,
        );

        expect(updated.workingHours?['mon']?.open, '08:30');
        expect(updated.workingHours?['sat']?.close, '14:00');
        expect(updated.workingHours?['sun']?.enabled, isFalse);
        expect(updated.defaultSlotDuration, 45);
        expect(updated.advanceBookingDays, 60);
        expect(updated.cancellationCutoffHours, 12);
        expect(updated.cancellationPolicyNote, 'Please cancel early.');
        expect(updated.notifyOnNewBooking, isFalse);
        expect(updated.notifyOnCancellation, isFalse);
        expect(organizations.myOrganization?.notifyOnNewBooking, isFalse);

        final stored = backend.organizations.firstWhere(
          (org) => org['id'] == 1,
        );
        expect(stored['defaultSlotDuration'], 45);
        expect(stored['notifyOnCancellation'], isFalse);

        final publicDetail = await organizations.fetchOrganization(1);
        expect(publicDetail.defaultSlotDuration, 45);
        expect(publicDetail.cancellationPolicyNote, 'Please cancel early.');
        expect(publicDetail.workingHours?['mon']?.enabled, isTrue);

        final client = testApiClientKeepingStorage(backend);
        final response = await client.dio.get('/api/organizations/1');
        final publicJson = Map<String, dynamic>.from(
          (response.data as Map)['organization'] as Map,
        );
        expect(publicJson.containsKey('notifyOnNewBooking'), isFalse);
        expect(publicJson.containsKey('notifyOnCancellation'), isFalse);
        expect(publicJson.containsKey('blockedDates'), isFalse);
        expect(publicJson.containsKey('ownerId'), isFalse);

        final cleared = await organizations.updateMyOrganization(
          cancellationPolicyNote: '   ',
        );
        expect(cleared.cancellationPolicyNote, isNull);
        expect(
          backend.requests.where(
            (r) => r.startsWith('PATCH') && r.contains('/api/organizations/me'),
          ),
          hasLength(2),
        );
      },
    );

    test('blocked dates can be fetched, added, and removed', () async {
      await auth.login('admin@bookmyslot.com', 'admin123');
      expect(await organizations.fetchBlockedDates(), isEmpty);
      expect(
        backend.requests.any(
          (r) =>
              r.startsWith('GET') &&
              r.contains('/api/organizations/me/blocked-dates'),
        ),
        isTrue,
      );

      final added = await organizations.addBlockedDate(
        date: '2030-01-05',
        reason: 'Team retreat',
      );
      expect(added.id, greaterThan(0));
      expect(added.date, '2030-01-05');
      expect(added.reason, 'Team retreat');
      expect(organizations.blockedDates.map((item) => item.date), [
        '2030-01-05',
      ]);

      final mine = await organizations.fetchMyOrganization();
      expect(mine?.blockedDates.single.reason, 'Team retreat');
      expect((await organizations.fetchBlockedDates()).single.id, added.id);

      final publicDetail = await organizations.fetchOrganization(1);
      expect(publicDetail.blockedDates, isEmpty);

      await expectLater(
        organizations.addBlockedDate(date: '2030-01-05'),
        throwsA(
          predicate((error) => error.toString().contains('already blocked')),
        ),
      );

      await organizations.removeBlockedDate(added.id);
      expect(organizations.blockedDates, isEmpty);
      expect(await organizations.fetchBlockedDates(), isEmpty);
      expect(
        backend.requests.any(
          (r) =>
              r.startsWith('DELETE') &&
              r.contains('/api/organizations/me/blocked-dates/${added.id}'),
        ),
        isTrue,
      );
    });

    test('slots store optional serviceName and price', () async {
      await auth.login('admin@bookmyslot.com', 'admin123');

      final created = await slots.createSlot(
        date: '2030-01-15',
        startTime: '09:00',
        endTime: '09:30',
        serviceName: '  Dental Checkup  ',
        price: 500,
      );
      expect(created.serviceName, 'Dental Checkup');
      expect(created.price, 500);
      expect(created.formattedPrice, '₹500');
      final stored = backend.slots.firstWhere((s) => s['id'] == created.id);
      expect(stored['serviceName'], 'Dental Checkup');
      expect(stored['price'], 500);

      final free = await slots.updateSlot(
        created.id,
        serviceName: 'Follow-up',
        price: 0,
      );
      expect(free.serviceName, 'Follow-up');
      expect(free.price, 0);
      expect(free.formattedPrice, 'Free');

      final cleared = await slots.updateSlot(created.id, serviceName: '');
      expect(cleared.serviceName, isNull);
      expect(cleared.price, 0);
    });

    test(
      'findByBusinessCode resolves public orgs and rejects unknown',
      () async {
        await auth.login('aarav@example.com', 'password123');

        final organization = await organizations.findByBusinessCode(
          '  citycare-4821  ',
        );
        expect(organization.id, 1);
        expect(organization.name, 'City Care Clinic');
        expect(organization.businessCode, 'CITYCARE-4821');
        expect(
          backend.requests.any(
            (r) =>
                r.startsWith('GET') && r.contains('/api/organizations/code/'),
          ),
          isTrue,
        );

        await expectLater(
          organizations.findByBusinessCode('UNKNOWN-0000'),
          throwsA(
            isA<Exception>().having(
              (e) => e.toString(),
              'message',
              contains('No business found with that code'),
            ),
          ),
        );
      },
    );
  });
}

/// Returns the active token from a fresh ApiClient sharing the same mock
/// storage (the storage is process-wide in tests until reset).
Future<String?> slotsApiToken(FakeBackend backend) async =>
    testApiClientKeepingStorage(backend).readToken();

class _RecordingNotificationService extends NotificationService {
  _RecordingNotificationService() : super(enabled: false);

  final List<({Booking booking, int minutesBefore})> scheduled = [];
  final List<int> cancelled = [];
  final List<int> confirmed = [];
  final List<int> cancelledShown = [];

  @override
  Future<void> showBookingConfirmed(Booking booking) async {
    confirmed.add(booking.id);
  }

  @override
  Future<void> showBookingCancelled(int bookingId) async {
    cancelledShown.add(bookingId);
  }

  @override
  Future<void> scheduleBookingReminder(
    Booking booking, {
    required int minutesBefore,
  }) async {
    scheduled.add((booking: booking, minutesBefore: minutesBefore));
  }

  @override
  Future<void> cancelBookingReminder(int bookingId) async {
    cancelled.add(bookingId);
  }
}
