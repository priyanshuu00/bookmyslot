import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:frontend/main.dart';
import 'package:frontend/models/organization_model.dart';
import 'package:frontend/services/api_client.dart';
import 'package:frontend/widgets/error_banner.dart';
import 'package:frontend/widgets/status_badge.dart';
import 'package:frontend/widgets/recommended_slot_card.dart';
import 'package:frontend/widgets/slot_card.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'fake_backend.dart';

Finder _outlinedButtonWithText(String label, {Finder? within}) {
  final button = find.ancestor(
    of: find.text(label),
    matching: find.byWidgetPredicate((widget) => widget is OutlinedButton),
  );
  return within == null
      ? button
      : find.descendant(of: within, matching: button);
}

OutlinedButton _buttonWidget(WidgetTester tester, Finder finder) =>
    tester.widget<OutlinedButton>(finder);

Future<void> _pumpApp(WidgetTester tester, ApiClient client) async {
  await tester.pumpWidget(BookMySlotApp(apiClient: client));
  await tester.pumpAndSettle();
}

Future<void> _login(WidgetTester tester, String email, String password) async {
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.at(0), email);
  await tester.enterText(fields.at(1), password);
  await tester.ensureVisible(find.widgetWithText(FilledButton, 'Sign in'));
  await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
  await tester.pumpAndSettle();
}

Future<void> _signInAs(
  WidgetTester tester,
  FakeBackend backend, {
  bool admin = false,
}) async {
  await _pumpApp(tester, testApiClient(backend));
  await _login(
    tester,
    admin ? 'admin@bookmyslot.com' : 'aarav@example.com',
    admin ? 'admin123' : 'password123',
  );
}

Future<void> _openAdminTab(WidgetTester tester, String label) async {
  final destination = find.descendant(
    of: find.byWidgetPredicate(
      (widget) => widget is NavigationBar || widget is NavigationRail,
    ),
    matching: find.text(label),
  );
  await tester.ensureVisible(destination);
  await tester.pumpAndSettle();
  await tester.tap(destination);
  await tester.pumpAndSettle();
}

Future<void> _fillBusinessForm(
  WidgetTester tester, {
  required String name,
  required String category,
  required String city,
  required String address,
  String? phone,
  String? description,
}) async {
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.at(0), name);
  await tester.enterText(fields.at(1), city);
  await tester.enterText(fields.at(2), address);
  if (phone != null) await tester.enterText(fields.at(3), phone);
  if (description != null) await tester.enterText(fields.at(4), description);
  final dropdown = find.byType(DropdownButtonFormField<OrganizationCategory>);
  await tester.ensureVisible(dropdown);
  await tester.pumpAndSettle();
  await tester.tap(dropdown);
  await tester.pumpAndSettle();
  final option = find.text(category).last;
  await tester.ensureVisible(option);
  await tester.pumpAndSettle();
  await tester.tap(option);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    // Widget tests run offline; use the platform fallback instead of fetching.
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Login screen renders without demo controls', (
    WidgetTester tester,
  ) async {
    final backend = FakeBackend();
    await _pumpApp(tester, testApiClient(backend));

    expect(find.text('BookMySlot'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('New here? Create an account'), findsOneWidget);
    expect(
      find.text('Own a business? Register your organization'),
      findsOneWidget,
    );
    expect(find.text('User'), findsNothing);
    expect(find.text('Admin'), findsNothing);
    expect(find.text('Demo access'), findsNothing);
    expect(find.text('Sign in with demo account'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Login validates input and shows backend errors', (
    WidgetTester tester,
  ) async {
    final backend = FakeBackend();
    await _pumpApp(tester, testApiClient(backend));

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);

    await tester.enterText(
      find.byType(EditableText).first,
      'wrong@example.com',
    );
    await tester.enterText(find.byType(EditableText).last, 'nope');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Invalid email or password'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Register validates, verifies OTP, and routes home', (
    WidgetTester tester,
  ) async {
    final backend = FakeBackend();
    final client = testApiClient(backend);
    await _pumpApp(tester, client);

    await tester.ensureVisible(find.text('New here? Create an account'));
    await tester.tap(find.text('New here? Create an account'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Create account'),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();
    expect(find.text('Name must be at least 2 characters'), findsOneWidget);
    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password must be at least 6 characters'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Test User');
    await tester.enterText(fields.at(1), 'test@example.com');
    await tester.enterText(fields.at(2), 'secret1');
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Create account'),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();
    expect(find.text('Verify your email'), findsOneWidget);
    expect(find.text('test@example.com'), findsOneWidget);
    expect(find.textContaining('Resend code in'), findsOneWidget);
    expect(await client.readToken(), isNull);

    await tester.enterText(find.byType(TextFormField), '000000');
    await tester.tap(find.widgetWithText(FilledButton, 'Verify & Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Invalid verification code'), findsOneWidget);
    expect(find.text('Verify your email'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), FakeBackend.validOtp);
    await tester.tap(find.widgetWithText(FilledButton, 'Verify & Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Hello, Test'), findsOneWidget);
    expect(find.text('No upcoming appointments'), findsOneWidget);
    expect(await client.readToken(), isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Organization sign-up verifies email, sets up business, and lands on Admin Home',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final backend = FakeBackend();
      final client = testApiClient(backend);
      await _pumpApp(tester, client);

      await tester.ensureVisible(find.text('New here? Create an account'));
      await tester.tap(find.text('New here? Create an account'));
      await tester.pumpAndSettle();

      final roleToggle = find.byKey(const ValueKey('register-role-toggle'));
      expect(roleToggle, findsOneWidget);
      expect(find.text('Customer'), findsOneWidget);
      expect(find.text('Business'), findsOneWidget);
      expect(
        find.text('Book appointments with local & online providers.'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(FilledButton, 'Create account'),
        findsOneWidget,
      );

      final businessSegment = find.descendant(
        of: roleToggle,
        matching: find.text('Business'),
      );
      await tester.ensureVisible(businessSegment);
      await tester.tap(businessSegment);
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(FilledButton, 'Continue as Business'),
        findsOneWidget,
      );
      expect(
        find.text('Create your organization account and manage slots.'),
        findsOneWidget,
      );

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Org Owner');
      await tester.enterText(fields.at(1), 'owner@example.com');
      await tester.enterText(fields.at(2), 'secret1');
      final continueButton = find.widgetWithText(
        FilledButton,
        'Continue as Business',
      );
      await tester.ensureVisible(continueButton);
      await tester.pumpAndSettle();
      await tester.tap(continueButton);
      await tester.pumpAndSettle();

      expect(find.text('Verify your email'), findsOneWidget);
      expect(find.text('owner@example.com'), findsOneWidget);
      expect(await client.readToken(), isNull);

      await tester.enterText(find.byType(TextFormField), FakeBackend.validOtp);
      final verifyButton = find.widgetWithText(
        FilledButton,
        'Verify & Continue',
      );
      await tester.ensureVisible(verifyButton);
      await tester.tap(verifyButton);
      await tester.pumpAndSettle();

      expect(
        find.text('Set up your organization to start managing slots'),
        findsOneWidget,
      );
      expect(find.text('Create your business profile'), findsNothing);
      expect(find.text('Slot manager'), findsNothing);

      await _fillBusinessForm(
        tester,
        name: 'Brave Paws Vet Clinic',
        category: 'CLINIC',
        city: 'Pune',
        address: '7 Koregaon Road',
      );
      final createButton = find.widgetWithText(FilledButton, 'Create business');
      await tester.ensureVisible(createButton);
      await tester.pumpAndSettle();
      await tester.tap(createButton);
      await tester.pumpAndSettle();

      expect(find.widgetWithText(AppBar, 'Dashboard'), findsOneWidget);
      expect(find.text('Brave Paws Vet Clinic'), findsOneWidget);
      expect(find.text('CLINIC'), findsOneWidget);
      expect(find.text('Create Slot'), findsOneWidget);
      expect(find.text('Scan QR'), findsOneWidget);
      expect(
        find.text('Set up your organization to start managing slots'),
        findsNothing,
      );
      expect(await client.readToken(), isNotNull);
      final owner = backend.users.firstWhere(
        (user) => user['email'] == 'owner@example.com',
      );
      expect(owner['role'], 'ADMIN');
      expect(
        backend.organizations.any(
          (org) =>
              org['ownerId'] == owner['id'] &&
              org['name'] == 'Brave Paws Vet Clinic',
        ),
        isTrue,
      );
      final navigator = tester.state<NavigatorState>(
        find.byType(Navigator).first,
      );
      expect(navigator.canPop(), isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Unverified login routes to Verify Email and verifies', (
    WidgetTester tester,
  ) async {
    final backend = FakeBackend();
    backend.addUnverifiedUser(
      name: 'Pending User',
      email: 'pending@example.com',
      password: 'secret1',
    );
    final client = testApiClient(backend);
    await _pumpApp(tester, client);

    await _login(tester, 'pending@example.com', 'secret1');
    expect(find.text('Verify your email'), findsOneWidget);
    expect(find.text('pending@example.com'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), FakeBackend.validOtp);
    await tester.tap(find.widgetWithText(FilledButton, 'Verify & Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Hello, Pending'), findsOneWidget);
    expect(find.text('No upcoming appointments'), findsOneWidget);
    expect(await client.readToken(), isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Forgot password resets via OTP and returns to login', (
    WidgetTester tester,
  ) async {
    final backend = FakeBackend();
    final client = testApiClient(backend);
    await _pumpApp(tester, client);

    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(find.text('Send reset code'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'aarav@example.com');
    await tester.tap(find.widgetWithText(FilledButton, 'Send reset code'));
    await tester.pumpAndSettle();
    expect(find.text('Check your email'), findsOneWidget);
    expect(find.text('aarav@example.com'), findsOneWidget);
    expect(find.textContaining('Resend code in'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '000000');
    await tester.enterText(fields.at(1), 'newpass1');
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Reset password'),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Reset password'));
    await tester.pumpAndSettle();
    expect(find.text('Invalid reset code'), findsOneWidget);

    await tester.enterText(fields.at(0), FakeBackend.validOtp);
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Reset password'),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Reset password'));
    await tester.pumpAndSettle();
    expect(
      find.text('Password reset successful. Please sign in.'),
      findsOneWidget,
    );
    expect(find.text('Welcome back'), findsOneWidget);

    await _login(tester, 'aarav@example.com', 'newpass1');
    expect(find.text('Hello, Aarav'), findsOneWidget);
    expect(await client.readToken(), isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Signed-in session restores and expired token returns to login', (
    WidgetTester tester,
  ) async {
    final backend = FakeBackend();
    await _signInAs(tester, backend);
    expect(find.text('Hello, Aarav'), findsOneWidget);

    // Simulate an app restart with the same stored token.
    await tester.pumpWidget(
      BookMySlotApp(
        key: UniqueKey(),
        apiClient: testApiClientKeepingStorage(backend),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Hello, Aarav'), findsOneWidget);

    // Expire the token on the server and restart again.
    backend.tokens.clear();
    await tester.pumpWidget(
      BookMySlotApp(
        key: UniqueKey(),
        apiClient: testApiClientKeepingStorage(backend),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(await testApiClientKeepingStorage(backend).readToken(), isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Real sign-in routes to the matching role home', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeBackend();
    await _signInAs(tester, backend);
    expect(find.text('Hello, Aarav'), findsOneWidget);
    expect(find.text('Next appointment'), findsOneWidget);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    final signOut = find.byKey(const ValueKey('settings-sign-out'));
    await tester.ensureVisible(signOut);
    await tester.pumpAndSettle();
    await tester.tap(signOut);
    await tester.pumpAndSettle();
    expect(find.text('Sign out of BookMySlot?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);

    await _login(tester, 'admin@bookmyslot.com', 'admin123');
    expect(find.widgetWithText(AppBar, 'Dashboard'), findsOneWidget);
    expect(find.text('Create Slot'), findsOneWidget);
    await _openAdminTab(tester, 'Business');
    expect(find.text('Sign Out'), findsOneWidget);
    expect(find.text('admin@bookmyslot.com'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Theme menu switches System, Light, and Dark', (
    WidgetTester tester,
  ) async {
    final backend = FakeBackend();
    await _signInAs(tester, backend);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app().themeMode, ThemeMode.light);

    Future<void> selectMode(String label) async {
      final appearance = find.text('Appearance');
      await tester.ensureVisible(appearance);
      await tester.pumpAndSettle();
      await tester.tap(appearance);
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    await selectMode('Dark');
    expect(app().themeMode, ThemeMode.dark);
    expect(
      Theme.of(tester.element(find.text('Settings'))).brightness,
      Brightness.dark,
    );

    await selectMode('Light');
    expect(app().themeMode, ThemeMode.light);
    expect(
      Theme.of(tester.element(find.text('Settings'))).brightness,
      Brightness.light,
    );

    await selectMode('System');
    expect(app().themeMode, ThemeMode.system);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Recommendations show on Home and Available Slots and open confirmation',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final backend = FakeBackend();
      await _signInAs(tester, backend);

      expect(find.text('Recommended for you'), findsOneWidget);
      expect(find.text('Based on your morning bookings'), findsOneWidget);
      expect(
        find.text('Matches your usual morning preference'),
        findsOneWidget,
      );

      final homeCard = find.byType(RecommendedSlotCard).first;
      await tester.ensureVisible(homeCard);
      await tester.pumpAndSettle();
      await tester.tap(homeCard);
      await tester.pumpAndSettle();
      expect(find.text('Selected slot'), findsOneWidget);
      expect(
        find.widgetWithText(FilledButton, 'Confirm booking'),
        findsOneWidget,
      );

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Available Slots'));
      await tester.tap(find.text('Available Slots'));
      await tester.pumpAndSettle();
      expect(find.text('Recommended for you'), findsOneWidget);
      expect(
        find.text('Matches your usual morning preference'),
        findsOneWidget,
      );

      await tester.tap(find.byType(RecommendedSlotCard).first);
      await tester.pumpAndSettle();
      expect(find.text('Selected slot'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('User books an available slot then cancels it from My Bookings', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeBackend();
    await _signInAs(tester, backend);
    await tester.tap(find.text('Available Slots'));
    await tester.pumpAndSettle();
    expect(find.text('Available Slots'), findsOneWidget);

    final slotCardTime = find.descendant(
      of: find.byType(SlotCard),
      matching: find.text('9:00 AM – 10:00 AM'),
    );
    await tester.ensureVisible(slotCardTime);
    await tester.tap(slotCardTime);
    await tester.pumpAndSettle();
    expect(find.text('Selected slot'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Confirm booking'));
    await tester.pumpAndSettle();
    expect(find.text('My Bookings'), findsOneWidget);
    expect(
      find.text('Booking confirmed. Find it under My Bookings.'),
      findsOneWidget,
    );
    expect(find.text('9:00 AM – 10:00 AM'), findsOneWidget);

    await tester.tap(_outlinedButtonWithText('Cancel booking').first);
    await tester.pumpAndSettle();
    expect(find.text('Cancel this booking?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Cancel booking'));
    await tester.pumpAndSettle();
    expect(find.text('9:00 AM – 10:00 AM'), findsNothing);
    expect(
      find.text('Booking cancelled. The slot is available again.'),
      findsOneWidget,
    );

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('9:00 AM – 10:00 AM'), findsOneWidget);
    expect(find.text('Cancelled'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Customer reschedules an upcoming booking from My Bookings', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeBackend();
    await _signInAs(tester, backend);
    await tester.ensureVisible(find.text('My Bookings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('My Bookings'));
    await tester.pumpAndSettle();

    final reschedule = find.byKey(const ValueKey('reschedule-booking-1'));
    await tester.ensureVisible(reschedule);
    await tester.pumpAndSettle();
    await tester.tap(reschedule);
    await tester.pumpAndSettle();

    expect(find.text('Reschedule appointment'), findsOneWidget);
    expect(find.text('Reschedules used: 0/2'), findsOneWidget);
    expect(find.byKey(const ValueKey('reschedule-slot-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('reschedule-slot-3')), findsOneWidget);
    expect(find.byKey(const ValueKey('reschedule-slot-2')), findsNothing);
    expect(
      backend.requests.any(
        (r) => r.contains('/api/slots') && r.contains('organizationId=1'),
      ),
      isTrue,
    );

    final confirm = find.widgetWithText(FilledButton, 'Confirm Reschedule');
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    final targetSlot = find.byKey(const ValueKey('reschedule-slot-1'));
    await tester.ensureVisible(targetSlot);
    await tester.pumpAndSettle();
    await tester.tap(targetSlot);
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);

    await tester.ensureVisible(confirm);
    await tester.pumpAndSettle();
    await tester.tap(confirm);
    await tester.pumpAndSettle();

    expect(find.text('Reschedule appointment'), findsNothing);
    expect(find.text('Appointment rescheduled.'), findsOneWidget);
    final stored = backend.bookings.firstWhere((b) => b['id'] == 1);
    expect(stored['slotId'], 1);
    expect(stored['rescheduledCount'], 1);
    expect(backend.slots.firstWhere((s) => s['id'] == 1)['status'], 'BOOKED');
    expect(
      backend.slots.firstWhere((s) => s['id'] == 2)['status'],
      'AVAILABLE',
    );
    expect(
      backend.requests.any(
        (r) =>
            r.startsWith('PATCH') && r.contains('/api/bookings/1/reschedule'),
      ),
      isTrue,
    );
    expect(find.byKey(const ValueKey('reschedule-booking-1')), findsOneWidget);
    expect(find.text('9:00 AM – 10:00 AM'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('QR ticket shows booking details and white scannable QR card', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeBackend();
    await _signInAs(tester, backend);
    expect(find.text('Show QR Ticket'), findsOneWidget);

    await tester.ensureVisible(find.text('Show QR Ticket'));
    await tester.tap(find.text('Show QR Ticket'));
    await tester.pumpAndSettle();

    expect(find.text('QR Ticket'), findsOneWidget);
    expect(find.text('#1'), findsOneWidget);
    expect(find.text('Confirmed'), findsOneWidget);
    expect(find.text('11:00 – 12:00'), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(
      backend.requests.any((r) => r.contains('/api/bookings/1/qr')),
      isTrue,
    );

    final qrCard = tester.widget<Container>(
      find.byKey(const ValueKey('qr-code-card')),
    );
    expect((qrCard.decoration as BoxDecoration).color, Colors.white);
    final qrView = tester.widget<QrImageView>(find.byType(QrImageView));
    expect(qrView.backgroundColor, Colors.white);
    expect(qrView.semanticsLabel, 'QR code for booking #1');
    expect(tester.takeException(), isNull);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('My Bookings'));
    await tester.tap(find.text('My Bookings'));
    await tester.pumpAndSettle();
    expect(find.text('Show QR Ticket'), findsWidgets);
    expect(find.text('Cancel booking'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Admin creates an online video slot', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeBackend();
    await _signInAs(tester, backend, admin: true);
    await tester.tap(find.text('Create Slot'));
    await tester.pumpAndSettle();
    expect(find.text('Session Mode'), findsOneWidget);

    await tester.ensureVisible(find.text('Online (Video)'));
    await tester.tap(find.text('Online (Video)'));
    await tester.pumpAndSettle();

    final submit = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.widgetWithText(FilledButton, 'Create slot'),
    );
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(backend.slots.last['mode'], 'ONLINE');
    expect(
      backend.requests.any(
        (r) => r.startsWith('POST') && r.contains('/api/slots'),
      ),
      isTrue,
    );
    await _openAdminTab(tester, 'Slots');
    await tester.scrollUntilVisible(
      find.text('Online Video'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Online Video'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Online booking shows locked countdown then unlocks', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeBackend();
    backend.slots.firstWhere((s) => s['id'] == 2)['mode'] = 'ONLINE';

    // Simulate a failed external launch so the copy-link fallback shows.
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const methodChannel = MethodChannel('plugins.flutter.io/url_launcher');
    messenger.setMockMethodCallHandler(methodChannel, (call) async => false);
    const windowsChannel = BasicMessageChannel<Object?>(
      'dev.flutter.pigeon.url_launcher_windows.UrlLauncherApi.launchUrl',
      StandardMessageCodec(),
    );
    messenger.setMockDecodedMessageHandler<Object?>(
      windowsChannel,
      (_) async => <Object?>[false],
    );
    addTearDown(() {
      messenger.setMockMethodCallHandler(methodChannel, null);
      messenger.setMockDecodedMessageHandler<Object?>(windowsChannel, null);
    });

    await _signInAs(tester, backend);
    expect(find.text('Online Video'), findsOneWidget);
    expect(find.text('Online Session'), findsOneWidget);
    expect(find.text('Show QR Ticket'), findsNothing);

    final now = DateTime.now().toUtc();
    backend.setMeetingWindow(
      1,
      unlockAt: now.add(const Duration(seconds: 3)),
      expiresAt: now.add(const Duration(hours: 1)),
    );
    await tester.ensureVisible(find.text('Online Session'));
    await tester.tap(find.text('Online Session'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    await tester.pump();

    expect(
      find.text('Your private video link unlocks 5 minutes before the session'),
      findsOneWidget,
    );
    expect(find.text('00:00:03'), findsOneWidget);
    expect(find.text('Join Video Session'), findsNothing);

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:00:02'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:00:01'), findsOneWidget);

    backend.setMeetingWindow(
      1,
      unlockAt: DateTime.now().toUtc().subtract(const Duration(minutes: 1)),
      expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    await tester.pump();

    expect(find.text('Your video room is ready'), findsOneWidget);
    expect(find.text('Join Video Session'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Join Video Session'));
    await tester.pumpAndSettle();
    expect(
      backend.requests.any(
        (r) => r.startsWith('POST') && r.contains('/api/bookings/1/join'),
      ),
      isTrue,
    );
    expect(find.byType(ErrorBanner), findsOneWidget);
    expect(find.text('Copy video link'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Admin can join an online session from all bookings', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeBackend();
    backend.slots.firstWhere((s) => s['id'] == 2)['mode'] = 'ONLINE';
    final now = DateTime.now().toUtc();
    backend.setMeetingWindow(
      1,
      unlockAt: now.subtract(const Duration(minutes: 1)),
      expiresAt: now.add(const Duration(hours: 1)),
    );

    await _signInAs(tester, backend, admin: true);
    await _openAdminTab(tester, 'Bookings');

    expect(find.text('Online Video'), findsOneWidget);
    expect(find.text('Join Online Session'), findsOneWidget);
    await tester.ensureVisible(find.text('Join Online Session'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Join Online Session'));
    await tester.pumpAndSettle();
    expect(find.text('Join Video Session'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Admin checks in a customer with the manual QR fallback', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeBackend();
    await _signInAs(tester, backend, admin: true);
    expect(find.text('Scan QR'), findsOneWidget);

    await tester.ensureVisible(find.text('Scan QR'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Scan QR'));
    await tester.pumpAndSettle();
    expect(find.text('Enter code manually'), findsOneWidget);

    await tester.tap(find.text('Enter code manually'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'qr-1');
    await tester.tap(find.text('Check in'));
    await tester.pumpAndSettle();

    expect(find.text('Check-in successful'), findsOneWidget);
    expect(find.text('Aarav Sharma'), findsOneWidget);
    expect(find.textContaining('11:00 – 12:00'), findsOneWidget);
    expect(find.text('Checked in at'), findsOneWidget);
    expect(backend.bookings.first['status'], 'CHECKED_IN');
    expect(
      backend.requests.any(
        (r) => r.contains('POST') && r.contains('/api/admin/check-in'),
      ),
      isTrue,
    );

    await tester.tap(find.text('Scan next'));
    await tester.pumpAndSettle();
    expect(find.text('Enter code manually'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Admin scan shows ErrorBanner on duplicate 409 check-in', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeBackend();
    backend.bookings.first['status'] = 'CHECKED_IN';
    backend.bookings.first['checkedInAt'] = DateTime.now()
        .toUtc()
        .toIso8601String();
    await _signInAs(tester, backend, admin: true);

    await tester.ensureVisible(find.text('Scan QR'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Scan QR'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enter code manually'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'qr-1');
    await tester.tap(find.text('Check in'));
    await tester.pumpAndSettle();

    expect(find.byType(ErrorBanner), findsOneWidget);
    expect(find.text('Customer is already checked in'), findsOneWidget);
    expect(find.text('Enter code manually'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Admin slot locks, delete confirmation, and all bookings list', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeBackend();
    await _signInAs(tester, backend, admin: true);
    await _openAdminTab(tester, 'Slots');
    expect(find.text('Slot manager'), findsOneWidget);

    final bookedCard = find.ancestor(
      of: find.text('11:00 AM – 12:00 PM'),
      matching: find.byType(SlotCard),
    );
    expect(
      _buttonWidget(
        tester,
        _outlinedButtonWithText('Edit', within: bookedCard),
      ).onPressed,
      isNull,
    );
    expect(
      _buttonWidget(
        tester,
        _outlinedButtonWithText('Delete', within: bookedCard),
      ).onPressed,
      isNull,
    );

    final historyCard = find.ancestor(
      of: find.text('2:00 PM – 3:00 PM'),
      matching: find.byType(SlotCard),
    );
    expect(
      _buttonWidget(
        tester,
        _outlinedButtonWithText('Edit', within: historyCard),
      ).onPressed,
      isNotNull,
    );
    expect(
      _buttonWidget(
        tester,
        _outlinedButtonWithText('Delete', within: historyCard),
      ).onPressed,
      isNull,
    );

    await tester.tap(find.text('Create Slot'));
    await tester.pumpAndSettle();
    expect(
      find.text('Pick a date and 24-hour start and end times.'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    final freeCard = find.ancestor(
      of: find.text('9:00 AM – 10:00 AM'),
      matching: find.byType(SlotCard),
    );
    await tester.ensureVisible(
      _outlinedButtonWithText('Delete', within: freeCard),
    );
    await tester.pumpAndSettle();
    await tester.tap(_outlinedButtonWithText('Delete', within: freeCard));
    await tester.pumpAndSettle();
    expect(find.text('Delete this slot?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Delete slot'));
    await tester.pumpAndSettle();
    expect(find.text('Slot deleted.'), findsOneWidget);
    expect(find.text('9:00 AM – 10:00 AM'), findsNothing);

    await _openAdminTab(tester, 'Bookings');
    expect(find.widgetWithText(AppBar, 'Bookings'), findsOneWidget);
    expect(find.text('Aarav Sharma'), findsWidgets);
    expect(find.textContaining('@example.com'), findsWidgets);
    expect(find.text('Confirmed'), findsWidgets);
    expect(find.text('Cancelled'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Admin marks bookings completed/no-show and opens history', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeBackend();
    backend.bookings.first['status'] = 'CHECKED_IN';
    backend.bookings.first['checkedInAt'] = DateTime.now()
        .toUtc()
        .toIso8601String();
    await _signInAs(tester, backend, admin: true);
    await _openAdminTab(tester, 'Bookings');

    final checkedInCard = find.ancestor(
      of: find.text('Checked In'),
      matching: find.byType(Card),
    );
    expect(
      find.descendant(of: checkedInCard, matching: find.text('Mark Completed')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: checkedInCard, matching: find.text('Mark No-Show')),
      findsNothing,
    );

    final completeButton = find.descendant(
      of: checkedInCard,
      matching: find.widgetWithText(OutlinedButton, 'Mark Completed'),
    );
    await tester.ensureVisible(completeButton);
    await tester.pumpAndSettle();
    await tester.tap(completeButton);
    await tester.pumpAndSettle();
    expect(find.text('Mark as completed?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Mark Completed'));
    await tester.pumpAndSettle();

    expect(find.text('Booking marked completed.'), findsOneWidget);
    expect(backend.bookings.first['status'], 'COMPLETED');

    final nehaCard = find.ancestor(
      of: find.text('Neha Verma'),
      matching: find.byType(Card),
    );
    expect(
      find.descendant(of: nehaCard, matching: find.text('Mark No-Show')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: nehaCard, matching: find.text('Mark Completed')),
      findsOneWidget,
    );

    final noShowButton = find.descendant(
      of: nehaCard,
      matching: find.widgetWithText(OutlinedButton, 'Mark No-Show'),
    );
    await tester.ensureVisible(noShowButton);
    await tester.pumpAndSettle();
    await tester.tap(noShowButton);
    await tester.pumpAndSettle();
    expect(find.text('Mark as no-show?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Mark No-Show'));
    await tester.pumpAndSettle();

    expect(find.text('Booking marked no-show.'), findsOneWidget);
    expect(backend.bookings[2]['status'], 'NO_SHOW');
    expect(
      find.descendant(of: nehaCard, matching: find.text('No Show')),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('Neha Verma'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Neha Verma'));
    await tester.pumpAndSettle();
    expect(find.text('Attendance history'), findsOneWidget);
    expect(find.text('Recent bookings'), findsOneWidget);
    expect(find.text('NORMAL'), findsOneWidget);
    expect(
      backend.requests.any((r) => r.contains('/api/admin/customers/3/history')),
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Admin analytics renders KPIs, charts, watchlist, and history', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeBackend();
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

    await _signInAs(tester, backend, admin: true);

    expect(find.widgetWithText(AppBar, 'Dashboard'), findsOneWidget);
    expect(find.text('Total Appointments'), findsOneWidget);
    expect(find.text('Attendance Rate'), findsOneWidget);
    expect(find.text('11.1%'), findsOneWidget);
    expect(find.text('No-Show Rate'), findsOneWidget);
    expect(find.text('55.6%'), findsOneWidget);
    expect(find.text('Status breakdown'), findsOneWidget);
    expect(find.byType(PieChart), findsOneWidget);
    expect(find.text('Popular times'), findsOneWidget);
    expect(find.byType(BarChart), findsOneWidget);
    expect(find.text('09:00'), findsOneWidget);

    await tester.ensureVisible(find.text('No-show watchlist'));
    await tester.pumpAndSettle();
    expect(find.text('No-show watchlist'), findsOneWidget);
    expect(find.text('Neha Verma'), findsOneWidget);
    expect(find.text('Aarav Sharma'), findsOneWidget);
    expect(find.text('3 no-shows of 4 bookings'), findsOneWidget);
    expect(find.text('2 no-shows of 5 bookings'), findsOneWidget);

    final flaggedBadge = tester.widget<StatusBadge>(
      find.ancestor(
        of: find.text('FLAGGED'),
        matching: find.byType(StatusBadge),
      ),
    );
    expect(flaggedBadge.tone, StatusTone.cancelled);
    final warningBadge = tester.widget<StatusBadge>(
      find.ancestor(
        of: find.text('WARNING'),
        matching: find.byType(StatusBadge),
      ),
    );
    expect(warningBadge.tone, StatusTone.confirmed);

    await tester.tap(find.text('Neha Verma'));
    await tester.pumpAndSettle();
    expect(find.text('Attendance history'), findsOneWidget);
    expect(find.text('Recent bookings'), findsOneWidget);
    expect(find.text('No-shows'), findsOneWidget);
    expect(find.text('09:00 – 10:00'), findsWidgets);
    expect(find.text('No Show'), findsWidgets);
    expect(
      backend.requests.any((r) => r.contains('/api/admin/customers/3/history')),
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Home discovers organizations by category/search and opens detail',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final backend = FakeBackend();
      await _signInAs(tester, backend);

      expect(find.text('Search & Discover'), findsOneWidget);
      final cityCard = find.byKey(const ValueKey('organization-card-1'));
      expect(
        find.descendant(of: cityCard, matching: find.text('City Care Clinic')),
        findsOneWidget,
      );
      expect(find.text('Glow Salon & Spa'), findsOneWidget);
      expect(find.text('Peak Fitness Studio'), findsOneWidget);
      expect(find.text('2 slots available'), findsOneWidget);
      for (final label in const [
        'All',
        'CLINIC',
        'SALON',
        'CONSULTING',
        'FITNESS',
        'EDUCATION',
        'OTHER',
      ]) {
        expect(find.widgetWithText(ChoiceChip, label), findsOneWidget);
      }

      final salonChip = find.widgetWithText(ChoiceChip, 'SALON');
      await tester.ensureVisible(salonChip);
      await tester.pumpAndSettle();
      await tester.tap(salonChip);
      await tester.pumpAndSettle();
      expect(find.text('Glow Salon & Spa'), findsOneWidget);
      expect(find.byKey(const ValueKey('organization-card-1')), findsNothing);
      expect(find.byKey(const ValueKey('organization-card-2')), findsOneWidget);
      expect(
        backend.requests.any(
          (r) =>
              r.contains('/api/organizations') && r.contains('category=SALON'),
        ),
        isTrue,
      );

      final allChip = find.widgetWithText(ChoiceChip, 'All');
      await tester.ensureVisible(allChip);
      await tester.pumpAndSettle();
      await tester.tap(allChip);
      await tester.pumpAndSettle();
      final search = find.byType(TextField);
      await tester.ensureVisible(search);
      await tester.enterText(search, 'City Care');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('organization-card-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('organization-card-2')), findsNothing);
      expect(find.text('Glow Salon & Spa'), findsNothing);
      expect(
        backend.requests.any(
          (r) => r.contains('/api/organizations') && r.contains('q=City'),
        ),
        isTrue,
      );

      final card = find.byKey(const ValueKey('organization-card-1'));
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await tester.tap(card);
      await tester.pumpAndSettle();

      expect(find.text('City Care Clinic'), findsWidgets);
      expect(find.text('12 MG Road'), findsWidgets);
      expect(find.text('Recommended for you'), findsOneWidget);
      expect(find.text('Available Slots'), findsOneWidget);
      expect(find.text('2 available'), findsOneWidget);
      expect(find.byType(SlotCard), findsNWidgets(2));
      expect(
        backend.requests.any((r) => r.contains('/api/organizations/1')),
        isTrue,
      );
      expect(
        backend.requests.any(
          (r) => r.contains('/api/slots') && r.contains('organizationId=1'),
        ),
        isTrue,
      );
      expect(
        backend.requests.any(
          (r) =>
              r.contains('/api/recommendations/slots') &&
              r.contains('organizationId=1'),
        ),
        isTrue,
      );

      final slotCard = find.byType(SlotCard).first;
      await tester.ensureVisible(slotCard);
      await tester.pumpAndSettle();
      await tester.tap(slotCard);
      await tester.pumpAndSettle();
      expect(find.text('Selected slot'), findsOneWidget);
      expect(find.text('City Care Clinic'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Customer HomeScreen hides the business onboarding entry', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeBackend();
    await _signInAs(tester, backend);

    expect(find.text('Hello, Aarav'), findsOneWidget);
    expect(find.text('List Your Business'), findsNothing);
    expect(find.text('Available Slots'), findsOneWidget);
    expect(find.text('Search & Discover'), findsOneWidget);
    expect(find.byTooltip('Settings'), findsOneWidget);
    expect(find.text('Sign out'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Customer Settings renders sections and toggles time and notifications',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      addTearDown(() => SharedPreferences.setMockInitialValues({}));

      final backend = FakeBackend();
      await _signInAs(tester, backend);
      expect(find.text('11:00 AM – 12:00 PM'), findsWidgets);

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(AppBar, 'Settings'), findsOneWidget);
      expect(find.text('Aarav Sharma'), findsOneWidget);
      expect(find.text('aarav@example.com'), findsOneWidget);
      expect(find.text('Verified'), findsOneWidget);
      expect(find.text('List Your Business'), findsNothing);
      expect(find.text('ACCOUNT PREFERENCES'), findsOneWidget);

      final timeFormat = find.byKey(const ValueKey('settings-time-format'));
      await tester.ensureVisible(timeFormat);
      await tester.pumpAndSettle();
      expect(find.text('12-hour (2:30 PM)'), findsOneWidget);
      await tester.tap(timeFormat);
      await tester.pumpAndSettle();
      expect(find.text('24-hour (14:30)'), findsOneWidget);

      final notificationsTile = find.byKey(
        const ValueKey('settings-notifications'),
      );
      await tester.ensureVisible(notificationsTile);
      await tester.pumpAndSettle();
      await tester.tap(notificationsTile);
      await tester.pumpAndSettle();

      expect(
        find.text('Appointment Reminders & Alerts (Phone)'),
        findsOneWidget,
      );
      expect(find.text('Remind Me Before'), findsOneWidget);
      expect(find.text('Email Confirmations & Cancellations'), findsOneWidget);

      final phoneToggle = find.byKey(
        const ValueKey('notification-phone-reminders'),
      );
      await tester.tap(phoneToggle);
      await tester.pumpAndSettle();
      final thirtyMinutes = find.widgetWithText(ChoiceChip, '30 min');
      expect(tester.widget<ChoiceChip>(thirtyMinutes).onSelected, isNull);

      await tester.tap(phoneToggle);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(thirtyMinutes).onSelected, isNotNull);
      await tester.tap(thirtyMinutes);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(thirtyMinutes).selected, isTrue);

      final emailToggle = find.byKey(const ValueKey('notification-email'));
      await tester.ensureVisible(emailToggle);
      await tester.pumpAndSettle();
      await tester.tap(emailToggle);
      await tester.pumpAndSettle();
      expect(backend.users.first['emailNotifications'], isFalse);
      expect(find.text('List Your Business'), findsNothing);

      Navigator.of(
        tester.element(find.text('Appointment Reminders & Alerts (Phone)')),
      ).pop();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('11:00 – 12:00'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Login business link opens Register pre-set to Business', (
    WidgetTester tester,
  ) async {
    final backend = FakeBackend();
    await _pumpApp(tester, testApiClient(backend));

    final businessLink = find.text(
      'Own a business? Register your organization',
    );
    await tester.ensureVisible(businessLink);
    await tester.tap(businessLink);
    await tester.pumpAndSettle();

    expect(
      find.widgetWithText(FilledButton, 'Continue as Business'),
      findsOneWidget,
    );
    expect(
      find.text('Create your organization account and manage slots.'),
      findsOneWidget,
    );

    final roleToggle = find.byKey(const ValueKey('register-role-toggle'));
    final customerSegment = find.descendant(
      of: roleToggle,
      matching: find.text('Customer'),
    );
    await tester.ensureVisible(customerSegment);
    await tester.tap(customerSegment);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Create account'), findsOneWidget);
    expect(
      find.text('Book appointments with local & online providers.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Admin without organization sees onboarding and creates profile',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final backend = FakeBackend();
      backend.addAdminWithoutOrganization(
        name: 'New Owner',
        email: 'owner@example.com',
        password: 'secret1',
      );
      await _pumpApp(tester, testApiClient(backend));
      await _login(tester, 'owner@example.com', 'secret1');

      expect(find.text('Set up your business'), findsOneWidget);
      expect(find.text('List Your Business'), findsOneWidget);
      expect(find.byType(ErrorBanner), findsNothing);
      expect(find.text('Create Slot'), findsNothing);
      expect(find.byType(NavigationBar), findsNothing);

      await tester.ensureVisible(find.text('List Your Business'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('List Your Business'));
      await tester.pumpAndSettle();
      expect(find.text('Create your business profile'), findsOneWidget);

      await _fillBusinessForm(
        tester,
        name: 'Fresh Fitness Hub',
        category: 'FITNESS',
        city: 'Pune',
        address: '9 Camp Road',
      );
      final createButton = find.widgetWithText(FilledButton, 'Create business');
      await tester.ensureVisible(createButton);
      await tester.pumpAndSettle();
      await tester.tap(createButton);
      await tester.pumpAndSettle();

      expect(find.widgetWithText(AppBar, 'Dashboard'), findsOneWidget);
      expect(find.text('Fresh Fitness Hub'), findsOneWidget);
      expect(find.text('FITNESS'), findsOneWidget);
      await _openAdminTab(tester, 'Business');
      expect(find.text('Edit Business Profile'), findsOneWidget);
      expect(find.text('Pune'), findsOneWidget);
      expect(find.text('9 Camp Road'), findsOneWidget);
      final ownerId = backend.users.firstWhere(
        (u) => u['email'] == 'owner@example.com',
      )['id'];
      expect(
        backend.organizations.any(
          (org) =>
              org['ownerId'] == ownerId && org['name'] == 'Fresh Fitness Hub',
        ),
        isTrue,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Admin tabs show dashboard, slot manager, filters, and profile', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeBackend();
    await _signInAs(tester, backend, admin: true);

    expect(find.widgetWithText(AppBar, 'Dashboard'), findsOneWidget);
    expect(find.text('City Care Clinic'), findsOneWidget);
    expect(find.text('CLINIC'), findsOneWidget);
    expect(find.text('Hello, Admin'), findsOneWidget);
    expect(find.text('Total Appointments'), findsOneWidget);

    await _openAdminTab(tester, 'Slots');
    expect(find.text('Slot manager'), findsOneWidget);
    for (final label in const ['Total', 'Available', 'Booked', 'Upcoming']) {
      expect(find.text(label), findsWidgets);
    }
    expect(find.widgetWithText(FilledButton, 'Create Slot'), findsOneWidget);

    final availableChip = find.widgetWithText(ChoiceChip, 'Available');
    await tester.ensureVisible(availableChip);
    await tester.pumpAndSettle();
    await tester.tap(availableChip);
    await tester.pumpAndSettle();
    expect(find.byType(SlotCard), findsNWidgets(2));
    expect(find.text('11:00 AM – 12:00 PM'), findsNothing);

    final bookedChip = find.widgetWithText(ChoiceChip, 'Booked');
    await tester.tap(bookedChip);
    await tester.pumpAndSettle();
    expect(find.byType(SlotCard), findsNWidgets(2));
    expect(find.text('11:00 AM – 12:00 PM'), findsOneWidget);
    expect(find.text('4:00 PM – 5:00 PM'), findsOneWidget);
    expect(find.text('9:00 AM – 10:00 AM'), findsNothing);

    final allChip = find.widgetWithText(ChoiceChip, 'All');
    await tester.tap(allChip);
    await tester.pumpAndSettle();
    expect(find.byType(SlotCard), findsNWidgets(4));

    await _openAdminTab(tester, 'Business');
    expect(find.text('Edit Business Profile'), findsOneWidget);
    expect(find.text('Mumbai'), findsOneWidget);
    expect(find.text('12 MG Road'), findsOneWidget);
    expect(find.text('Sign Out'), findsOneWidget);

    final editButton = find.text('Edit Business Profile');
    await tester.ensureVisible(editButton);
    await tester.pumpAndSettle();
    await tester.tap(editButton);
    await tester.pumpAndSettle();
    expect(find.text('Update your business profile'), findsOneWidget);
    expect(find.text('Edit Business Profile'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).first,
      'City Care Clinic & Wellness',
    );
    final saveButton = find.widgetWithText(FilledButton, 'Save changes');
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('Business profile updated.'), findsOneWidget);
    expect(find.text('City Care Clinic & Wellness'), findsOneWidget);
    expect(backend.organizations.first['name'], 'City Care Clinic & Wellness');
    expect(
      backend.requests.any(
        (r) => r.startsWith('PATCH') && r.contains('/api/organizations/me'),
      ),
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Admin lands on Dashboard and navigates all four tabs', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeBackend();
    await _signInAs(tester, backend, admin: true);

    expect(find.widgetWithText(AppBar, 'Dashboard'), findsOneWidget);
    expect(find.text('City Care Clinic'), findsOneWidget);
    expect(find.text('Create Slot'), findsOneWidget);
    expect(find.text('Scan QR'), findsOneWidget);
    expect(find.text('Total Appointments'), findsOneWidget);

    await _openAdminTab(tester, 'Slots');
    expect(find.widgetWithText(AppBar, 'Slots'), findsOneWidget);
    expect(find.text('Slot manager'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);

    await _openAdminTab(tester, 'Bookings');
    expect(find.widgetWithText(AppBar, 'Bookings'), findsOneWidget);
    expect(find.text('Aarav Sharma'), findsWidgets);

    await _openAdminTab(tester, 'Business');
    expect(find.widgetWithText(AppBar, 'Business'), findsOneWidget);
    expect(find.text('Edit Business Profile'), findsOneWidget);
    expect(find.text('admin@bookmyslot.com'), findsOneWidget);
    expect(find.text('Sign Out'), findsOneWidget);

    final darkSegment = find.text('Dark');
    await tester.ensureVisible(darkSegment);
    await tester.pumpAndSettle();
    await tester.tap(darkSegment);
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );

    await _openAdminTab(tester, 'Dashboard');
    expect(find.widgetWithText(AppBar, 'Dashboard'), findsOneWidget);
    expect(find.text('Total Appointments'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Organization detail shows public hours and policies without private settings',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final backend = FakeBackend();
      backend.blockedDates.add({
        'id': 1,
        'organizationId': 1,
        'date': '2030-01-01',
        'reason': 'Private retreat',
        'createdAt': DateTime.now().toUtc().toIso8601String(),
      });
      await _signInAs(tester, backend);

      final card = find.byKey(const ValueKey('organization-card-1'));
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await tester.tap(card);
      await tester.pumpAndSettle();

      expect(find.text('Hours & Policies'), findsOneWidget);
      expect(find.text('9:00 AM \u2013 6:00 PM'), findsNWidgets(5));
      expect(find.text('10:00 AM \u2013 2:00 PM'), findsOneWidget);
      expect(find.text('Closed'), findsOneWidget);
      expect(find.text('Typical appointment: 30 min'), findsOneWidget);
      expect(find.text('Advance booking: up to 30 days'), findsOneWidget);
      expect(
        find.text('Free cancellation up to 24 hours before the appointment.'),
        findsOneWidget,
      );
      expect(
        find.text('Please reschedule at least a day in advance.'),
        findsOneWidget,
      );
      expect(find.text('New Booking Alerts'), findsNothing);
      expect(find.text('Cancellation Alerts'), findsNothing);
      expect(find.textContaining('Private retreat'), findsNothing);

      final slotCard = find.byType(SlotCard).first;
      await tester.ensureVisible(slotCard);
      await tester.pumpAndSettle();
      await tester.tap(slotCard);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('booking-policy-callout')),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          'Free cancellation up to 24 hours before the appointment.',
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('Please reschedule at least a day in advance.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Admin Business tab sections update booking settings and blocked dates',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final backend = FakeBackend();
      await _signInAs(tester, backend, admin: true);
      await _openAdminTab(tester, 'Business');

      for (final label in const [
        'BUSINESS',
        'PUBLIC BOOKING SETTINGS',
        'ORGANIZATION SETTINGS',
        'APPEARANCE',
        'ACCOUNT',
        'Working Hours',
        'Manage availability',
        'Appointment Settings',
        'Duration and booking window',
        'Booking Policies',
        'Cancellations, reschedules & rules',
        'Notifications',
        'Manage business email alerts',
        'Blocked Dates',
        'Manage unavailable dates',
        'Change Password',
        'Sign Out',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }

      final workingHoursTile = find.byKey(
        const ValueKey('admin-working-hours'),
      );
      await tester.ensureVisible(workingHoursTile);
      await tester.pumpAndSettle();
      await tester.tap(workingHoursTile);
      await tester.pumpAndSettle();
      final sundaySwitch = find.byKey(const ValueKey('working-day-sun'));
      await tester.ensureVisible(sundaySwitch);
      await tester.pumpAndSettle();
      await tester.tap(sundaySwitch);
      await tester.pumpAndSettle();
      final workingSave = find.byKey(const ValueKey('working-hours-save'));
      await tester.ensureVisible(workingSave);
      await tester.pumpAndSettle();
      await tester.tap(workingSave);
      await tester.pumpAndSettle();
      expect(find.text('Working hours updated.'), findsOneWidget);
      expect(
        backend.organizations.first['workingHours']['sun']['enabled'],
        isTrue,
      );

      final appointmentTile = find.byKey(
        const ValueKey('admin-appointment-settings'),
      );
      await tester.ensureVisible(appointmentTile);
      await tester.pumpAndSettle();
      await tester.tap(appointmentTile);
      await tester.pumpAndSettle();
      final durationChip = find.widgetWithText(ChoiceChip, '45 min');
      await tester.ensureVisible(durationChip);
      await tester.pumpAndSettle();
      await tester.tap(durationChip);
      await tester.pumpAndSettle();
      final advanceChip = find.widgetWithText(ChoiceChip, '60 days');
      await tester.ensureVisible(advanceChip);
      await tester.pumpAndSettle();
      await tester.tap(advanceChip);
      await tester.pumpAndSettle();
      final appointmentSave = find.byKey(
        const ValueKey('appointment-settings-save'),
      );
      await tester.ensureVisible(appointmentSave);
      await tester.pumpAndSettle();
      await tester.tap(appointmentSave);
      await tester.pumpAndSettle();
      expect(find.text('Appointment settings updated.'), findsOneWidget);
      expect(backend.organizations.first['defaultSlotDuration'], 45);
      expect(backend.organizations.first['advanceBookingDays'], 60);

      final policiesTile = find.byKey(const ValueKey('admin-booking-policies'));
      await tester.ensureVisible(policiesTile);
      await tester.pumpAndSettle();
      await tester.tap(policiesTile);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Applies to customer cancellations & reschedules (max 2 reschedules per booking).',
        ),
        findsOneWidget,
      );
      final cutoffChip = find.widgetWithText(ChoiceChip, '12h');
      await tester.ensureVisible(cutoffChip);
      await tester.pumpAndSettle();
      await tester.tap(cutoffChip);
      await tester.pumpAndSettle();
      final noteField = find.byKey(const ValueKey('booking-policy-note'));
      await tester.ensureVisible(noteField);
      await tester.enterText(
        noteField,
        'Free cancellation up to 12 hours before the appointment.',
      );
      final policiesSave = find.byKey(const ValueKey('booking-policies-save'));
      await tester.ensureVisible(policiesSave);
      await tester.pumpAndSettle();
      await tester.tap(policiesSave);
      await tester.pumpAndSettle();
      expect(find.text('Booking policies updated.'), findsOneWidget);
      expect(backend.organizations.first['cancellationCutoffHours'], 12);
      expect(
        backend.organizations.first['cancellationPolicyNote'],
        'Free cancellation up to 12 hours before the appointment.',
      );

      final notificationsTile = find.byKey(
        const ValueKey('admin-notifications'),
      );
      await tester.ensureVisible(notificationsTile);
      await tester.pumpAndSettle();
      await tester.tap(notificationsTile);
      await tester.pumpAndSettle();
      final newBookingSwitch = find.byKey(const ValueKey('notify-new-booking'));
      await tester.ensureVisible(newBookingSwitch);
      await tester.pumpAndSettle();
      await tester.tap(newBookingSwitch);
      await tester.pumpAndSettle();
      final cancellationSwitch = find.byKey(
        const ValueKey('notify-on-cancellation'),
      );
      await tester.ensureVisible(cancellationSwitch);
      await tester.pumpAndSettle();
      await tester.tap(cancellationSwitch);
      await tester.pumpAndSettle();
      final notificationsSave = find.byKey(
        const ValueKey('notifications-save'),
      );
      await tester.ensureVisible(notificationsSave);
      await tester.pumpAndSettle();
      await tester.tap(notificationsSave);
      await tester.pumpAndSettle();
      expect(find.text('Notification settings updated.'), findsOneWidget);
      expect(backend.organizations.first['notifyOnNewBooking'], isFalse);
      expect(backend.organizations.first['notifyOnCancellation'], isFalse);

      final blockedDatesTile = find.byKey(
        const ValueKey('admin-blocked-dates'),
      );
      await tester.ensureVisible(blockedDatesTile);
      await tester.pumpAndSettle();
      await tester.tap(blockedDatesTile);
      await tester.pumpAndSettle();
      expect(find.text('No blocked dates yet.'), findsOneWidget);

      final addBlockedDate = find.byKey(const ValueKey('add-blocked-date'));
      await tester.ensureVisible(addBlockedDate);
      await tester.pumpAndSettle();
      await tester.tap(addBlockedDate);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('blocked-date-reason')),
        'Team retreat',
      );
      await tester.tap(find.byKey(const ValueKey('blocked-date-submit')));
      await tester.pumpAndSettle();
      expect(find.text('Team retreat'), findsOneWidget);
      expect(backend.blockedDates, hasLength(1));

      final blockedId = backend.blockedDates.single['id'];
      final deleteButton = find.byKey(
        ValueKey('blocked-date-delete-$blockedId'),
      );
      await tester.ensureVisible(deleteButton);
      await tester.pumpAndSettle();
      await tester.tap(deleteButton);
      await tester.pumpAndSettle();
      expect(backend.blockedDates, isEmpty);
      expect(find.text('No blocked dates yet.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Admin Account section changes password and confirms sign out', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeBackend();
    await _signInAs(tester, backend, admin: true);
    await _openAdminTab(tester, 'Business');

    final changePasswordTile = find.byKey(
      const ValueKey('admin-change-password'),
    );
    await tester.ensureVisible(changePasswordTile);
    await tester.pumpAndSettle();
    await tester.tap(changePasswordTile);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('admin-password-current')),
      'admin123',
    );
    await tester.enterText(
      find.byKey(const ValueKey('admin-password-new')),
      'newpass1',
    );
    await tester.enterText(
      find.byKey(const ValueKey('admin-password-confirm')),
      'newpass1',
    );
    final passwordSubmit = find.byKey(const ValueKey('admin-password-submit'));
    await tester.ensureVisible(passwordSubmit);
    await tester.pumpAndSettle();
    await tester.tap(passwordSubmit);
    await tester.pumpAndSettle();
    expect(find.text('Password updated.'), findsOneWidget);
    expect(
      backend.users.firstWhere(
        (user) => user['email'] == 'admin@bookmyslot.com',
      )['password'],
      'newpass1',
    );

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    final signOutButton = find.widgetWithText(OutlinedButton, 'Sign Out');
    await tester.ensureVisible(signOutButton);
    await tester.pumpAndSettle();
    await tester.tap(signOutButton);
    await tester.pumpAndSettle();
    expect(find.text('Sign out of BookMySlot?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Sign out of BookMySlot?'), findsNothing);

    await tester.ensureVisible(signOutButton);
    await tester.pumpAndSettle();
    await tester.tap(signOutButton);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Admin creates a slot with service name and price and renders them on SlotCard',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final backend = FakeBackend();
      await _signInAs(tester, backend, admin: true);
      await tester.tap(find.text('Create Slot'));
      await tester.pumpAndSettle();

      final serviceField = find.byKey(const ValueKey('slot-service-name'));
      await tester.ensureVisible(serviceField);
      await tester.enterText(serviceField, 'Dental Checkup');
      final priceField = find.byKey(const ValueKey('slot-price'));
      await tester.ensureVisible(priceField);
      await tester.enterText(priceField, '500');

      final submit = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.widgetWithText(FilledButton, 'Create slot'),
      );
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(backend.slots.last['serviceName'], 'Dental Checkup');
      expect(backend.slots.last['price'], 500);

      await _openAdminTab(tester, 'Slots');
      await tester.scrollUntilVisible(
        find.text('Dental Checkup'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Dental Checkup'), findsOneWidget);
      expect(find.text('₹500'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Customer enters business code to open organization detail', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeBackend();
    await _signInAs(tester, backend);

    final enterCodeButton = find.byKey(const ValueKey('enter-business-code'));
    await tester.ensureVisible(enterCodeButton);
    await tester.pumpAndSettle();
    await tester.tap(enterCodeButton);
    await tester.pumpAndSettle();

    final codeInput = find.byKey(const ValueKey('business-code-input'));
    await tester.enterText(codeInput, 'citycare-4821');
    expect(
      tester.widget<TextField>(codeInput).controller!.text,
      'CITYCARE-4821',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Find Business'));
    await tester.pumpAndSettle();

    expect(find.text('City Care Clinic'), findsWidgets);
    expect(find.text('Hours & Policies'), findsOneWidget);
    expect(find.text('Enter business code'), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.ensureVisible(enterCodeButton);
    await tester.pumpAndSettle();
    await tester.tap(enterCodeButton);
    await tester.pumpAndSettle();
    await tester.enterText(codeInput, 'UNKNOWN-0000');
    await tester.tap(find.widgetWithText(FilledButton, 'Find Business'));
    await tester.pumpAndSettle();

    expect(find.text('Enter business code'), findsOneWidget);
    expect(find.text('No business found with that code'), findsOneWidget);
    expect(find.text('Hours & Policies'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Admin Business tab displays business code and copies it', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    String? copiedText;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copiedText = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    final backend = FakeBackend();
    await _signInAs(tester, backend, admin: true);
    await _openAdminTab(tester, 'Business');

    expect(
      find.byKey(const ValueKey('admin-business-code-card')),
      findsOneWidget,
    );
    expect(find.text('CITYCARE-4821'), findsOneWidget);
    expect(find.text('Copy Code'), findsOneWidget);

    final copyButton = find.byKey(const ValueKey('copy-business-code'));
    await tester.ensureVisible(copyButton);
    await tester.pumpAndSettle();
    await tester.tap(copyButton);
    await tester.pumpAndSettle();
    expect(copiedText, 'CITYCARE-4821');
    expect(
      find.text('Business code copied! Share it with customers.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Admin wide layout uses NavigationRail', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeBackend();
    await _signInAs(tester, backend, admin: true);

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await _openAdminTab(tester, 'Slots');
    expect(find.widgetWithText(AppBar, 'Slots'), findsOneWidget);
    expect(find.text('Slot manager'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
