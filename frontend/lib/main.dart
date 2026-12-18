import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'models/user_model.dart';
import 'providers/auth_provider.dart';
import 'providers/booking_provider.dart';
import 'providers/organization_provider.dart';
import 'providers/slot_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/admin_home_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/api_client.dart';
import 'theme/app_theme.dart';
import 'widgets/state_views.dart';

void main() {
  runApp(const BookMySlotApp());
}

class BookMySlotApp extends StatelessWidget {
  const BookMySlotApp({super.key, this.apiClient});

  /// Optional client injected by tests to run offline.
  final ApiClient? apiClient;

  @override
  Widget build(BuildContext context) {
    final client = apiClient ?? ApiClient();
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(client)..restoreSession(),
        ),
        ChangeNotifierProvider(create: (_) => SlotProvider(client)),
        ChangeNotifierProvider(
          create: (context) =>
              BookingProvider(client, context.read<SlotProvider>()),
        ),
        ChangeNotifierProvider(
          create: (context) =>
              OrganizationProvider(client, context.read<AuthProvider>()),
        ),
        ChangeNotifierProvider(create: (_) => ThemeProvider()..load()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, theme, _) => MaterialApp(
          title: 'BookMySlot',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: theme.mode,
          home: const AuthGate(),
        ),
      ),
    );
  }
}

/// Shows a splash while restoring the session, login when signed out, and the
/// role home when signed in.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  AuthProvider? _auth;
  User? _lastUser;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.read<AuthProvider>();
    if (!identical(_auth, auth)) {
      _auth?.removeListener(_handleAuthChange);
      _auth = auth;
      _lastUser = auth.user;
      auth.addListener(_handleAuthChange);
    }
  }

  void _handleAuthChange() {
    final auth = _auth;
    if (auth == null) return;
    final wasSignedIn = _lastUser != null;
    _lastUser = auth.user;
    if (wasSignedIn && auth.user == null) {
      // Sign-out (for example an expired token) closes any pushed routes.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).popUntil((route) => route.isFirst);
      });
    }
  }

  @override
  void dispose() {
    _auth?.removeListener(_handleAuthChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (auth.isRestoring) {
      return Scaffold(
        body: SafeArea(
          child: LoadingView(
            message: auth.isWakingUp
                ? 'Waking up server, please wait...'
                : 'Loading BookMySlot…',
          ),
        ),
      );
    }
    final user = auth.user;
    if (user == null) return const LoginScreen();
    return user.role == UserRole.admin
        ? const AdminHomeScreen()
        : const HomeScreen();
  }
}
