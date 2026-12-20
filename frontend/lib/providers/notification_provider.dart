import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_model.dart';
import '../services/api_client.dart';
import 'auth_provider.dart';

/// Stores local reminder settings and syncs email notification preferences.
class NotificationProvider extends ChangeNotifier {
  NotificationProvider(this._api, this._auth);

  static const Set<int> supportedReminderMinutes = {5, 15, 30, 60};
  static const String _localEnabledKey = 'notifications.localRemindersEnabled';
  static const String _minutesKey = 'notifications.reminderMinutesBefore';

  final ApiClient _api;
  final AuthProvider _auth;

  bool _localRemindersEnabled = true;
  int _reminderMinutesBefore = 15;

  bool get localRemindersEnabled => _localRemindersEnabled;
  int get reminderMinutesBefore => _reminderMinutesBefore;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _localRemindersEnabled = prefs.getBool(_localEnabledKey) ?? true;
      final minutes = prefs.getInt(_minutesKey) ?? 15;
      _reminderMinutesBefore = supportedReminderMinutes.contains(minutes)
          ? minutes
          : 15;
      notifyListeners();
    } catch (_) {
      // Local settings fall back to defaults when storage is unavailable.
    }
  }

  Future<void> setLocalRemindersEnabled(bool value) async {
    if (_localRemindersEnabled == value) return;
    _localRemindersEnabled = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_localEnabledKey, value);
    } catch (_) {
      // Keep the in-memory setting for this session.
    }
  }

  Future<void> setReminderMinutesBefore(int minutes) async {
    if (!supportedReminderMinutes.contains(minutes)) {
      throw ArgumentError.value(
        minutes,
        'minutes',
        'Unsupported reminder time',
      );
    }
    if (_reminderMinutesBefore == minutes) return;
    _reminderMinutesBefore = minutes;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_minutesKey, minutes);
    } catch (_) {
      // Keep the in-memory setting for this session.
    }
  }

  /// PATCH `/api/auth/preferences` and refresh the signed-in user.
  Future<void> updateEmailNotifications(bool enabled) async {
    try {
      final response = await _api.dio.patch(
        '/api/auth/preferences',
        data: {'emailNotifications': enabled},
      );
      final data = Map<String, dynamic>.from(response.data as Map);
      final rawUser = data['user'] is Map
          ? Map<String, dynamic>.from(data['user'] as Map)
          : data;
      final current = _auth.user;
      if (current == null) return;
      _auth.updateUser(User.fromJson({...current.toJson(), ...rawUser}));
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    }
  }
}
