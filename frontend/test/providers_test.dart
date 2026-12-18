import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:frontend/models/booking_model.dart';
import 'package:frontend/models/slot_model.dart';
import 'package:frontend/models/user_model.dart';
import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/providers/booking_provider.dart';
import 'package:frontend/providers/slot_provider.dart';
import 'package:frontend/providers/theme_provider.dart';

import 'fake_backend.dart';

void main() {
  group('API providers', () {
    late FakeBackend backend;
    late AuthProvider auth;
    late SlotProvider slots;
    late BookingProvider bookings;

    setUp(() {
      backend = FakeBackend();
      final api = testApiClient(backend);
      auth = AuthProvider(api);
      slots = SlotProvider(api);
      bookings = BookingProvider(api, slots);
    });

    test('ThemeProvider persists light, dark, and system modes', () async {
      FlutterSecureStorage.setMockInitialValues({});
      final theme = ThemeProvider();
      await theme.load();
      expect(theme.mode, ThemeMode.system);

      await theme.setMode(ThemeMode.dark);
      expect(theme.mode, ThemeMode.dark);

      final restored = ThemeProvider();
      await restored.load();
      expect(restored.mode, ThemeMode.dark);

      await restored.setMode(ThemeMode.light);
      expect(restored.mode, ThemeMode.light);

      await restored.setMode(ThemeMode.system);
      expect(restored.mode, ThemeMode.system);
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
  });
}

/// Returns the active token from a fresh ApiClient sharing the same mock
/// storage (the storage is process-wide in tests until reset).
Future<String?> slotsApiToken(FakeBackend backend) async =>
    testApiClientKeepingStorage(backend).readToken();
