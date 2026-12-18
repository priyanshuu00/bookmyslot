import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';

/// Persists the chosen theme mode in secure storage.
class ThemeProvider extends ChangeNotifier {
  ThemeProvider({this.storage = const FlutterSecureStorage()});

  static const String storageKey = 'theme_mode';

  final FlutterSecureStorage storage;
  ThemeMode _mode = ThemeMode.system;

  ThemeMode get mode => _mode;

  Future<void> load() async {
    final saved = await storage.read(key: storageKey);
    final mode = ThemeMode.values
        .where((value) => value.name == saved)
        .firstOrNull;
    if (mode == null || mode == _mode) return;
    _mode = mode;
    notifyListeners();
  }

  Future<void> setMode(ThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    await storage.write(key: storageKey, value: mode.name);
  }
}
