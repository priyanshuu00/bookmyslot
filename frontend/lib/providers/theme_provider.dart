import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists the chosen theme mode and 12h/24h time preference.
class ThemeProvider extends ChangeNotifier {
  ThemeProvider({this.storage = const FlutterSecureStorage()});

  static const String storageKey = 'theme_mode';
  static const String timeFormatKey = 'use_24_hour_format';

  final FlutterSecureStorage storage;
  ThemeMode _mode = ThemeMode.light;
  bool _use24HourFormat = false;

  ThemeMode get mode => _mode;
  bool get use24HourFormat => _use24HourFormat;

  Future<void> load() async {
    try {
      final saved = await storage.read(key: storageKey);
      final mode = ThemeMode.values
          .where((value) => value.name == saved)
          .firstOrNull;
      if (mode != null && mode != _mode) {
        _mode = mode;
        notifyListeners();
      }
    } catch (_) {
      // Keep the in-memory theme if secure storage is unavailable.
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final use24Hour = prefs.getBool(timeFormatKey) ?? false;
      if (use24Hour != _use24HourFormat) {
        _use24HourFormat = use24Hour;
        notifyListeners();
      }
    } catch (_) {
      // Keep the in-memory time format if preferences are unavailable.
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    await storage.write(key: storageKey, value: mode.name);
  }

  Future<void> setUse24HourFormat(bool value) async {
    if (value == _use24HourFormat) return;
    _use24HourFormat = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(timeFormatKey, value);
    } catch (_) {
      // Keep the in-memory setting for this session.
    }
  }
}
