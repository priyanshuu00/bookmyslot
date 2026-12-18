import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'package:frontend/main.dart';
import 'package:frontend/services/api_client.dart';
import 'package:frontend/widgets/recommended_slot_card.dart';
import 'package:frontend/widgets/slot_card.dart';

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

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);

    await _login(tester, 'admin@bookmyslot.com', 'admin123');
    expect(find.text('Slot manager'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Theme menu switches System, Light, and Dark', (
    WidgetTester tester,
  ) async {
    final backend = FakeBackend();
    await _signInAs(tester, backend);

    MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app().themeMode, ThemeMode.system);

    Future<void> selectMode(String label) async {
      await tester.tap(find.byTooltip('Theme mode'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.ancestor(
          of: find.text(label),
          matching: find.byType(CheckedPopupMenuItem<ThemeMode>),
        ),
      );
      await tester.pumpAndSettle();
    }

    await selectMode('Dark');
    expect(app().themeMode, ThemeMode.dark);
    expect(
      Theme.of(tester.element(find.text('Hello, Aarav'))).brightness,
      Brightness.dark,
    );

    await selectMode('Light');
    expect(app().themeMode, ThemeMode.light);
    expect(
      Theme.of(tester.element(find.text('Hello, Aarav'))).brightness,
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
      matching: find.text('09:00 – 10:00'),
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
    expect(find.text('09:00 – 10:00'), findsOneWidget);

    await tester.tap(_outlinedButtonWithText('Cancel booking').first);
    await tester.pumpAndSettle();
    expect(find.text('Cancel this booking?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Cancel booking'));
    await tester.pumpAndSettle();
    expect(find.text('09:00 – 10:00'), findsNothing);
    expect(
      find.text('Booking cancelled. The slot is available again.'),
      findsOneWidget,
    );

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('09:00 – 10:00'), findsOneWidget);
    expect(find.text('Cancelled'), findsWidgets);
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
    expect(find.text('Slot manager'), findsOneWidget);

    final bookedCard = find.ancestor(
      of: find.text('11:00 – 12:00'),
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
      of: find.text('14:00 – 15:00'),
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

    await tester.tap(find.text('Create slot'));
    await tester.pumpAndSettle();
    expect(
      find.text('Pick a date and 24-hour start and end times.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    final freeCard = find.ancestor(
      of: find.text('09:00 – 10:00'),
      matching: find.byType(SlotCard),
    );
    await tester.ensureVisible(
      _outlinedButtonWithText('Delete', within: freeCard),
    );
    await tester.tap(_outlinedButtonWithText('Delete', within: freeCard));
    await tester.pumpAndSettle();
    expect(find.text('Delete this slot?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Delete slot'));
    await tester.pumpAndSettle();
    expect(find.text('Slot deleted.'), findsOneWidget);
    expect(find.text('09:00 – 10:00'), findsNothing);

    await tester.ensureVisible(find.text('View all bookings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View all bookings'));
    await tester.pumpAndSettle();
    expect(find.text('All bookings'), findsOneWidget);
    expect(find.text('Aarav Sharma'), findsWidgets);
    expect(find.textContaining('@example.com'), findsWidgets);
    expect(find.text('Confirmed'), findsWidgets);
    expect(find.text('Cancelled'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
