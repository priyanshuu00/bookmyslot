import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../services/api_client.dart';

/// Holds the signed-in user and the stored JWT session.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._api) {
    _api.onUnauthorized = _handleUnauthorized;
  }

  final ApiClient _api;
  User? _user;
  bool _isLoading = false;
  bool _isRestoring = false;

  User? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get isAdmin => _user?.role == UserRole.admin;
  bool get isLoading => _isLoading;
  bool get isRestoring => _isRestoring;

  /// Restores the signed-in user from the saved token on app startup.
  Future<void> restoreSession() async {
    _isRestoring = true;
    notifyListeners();
    try {
      final token = await _api.readToken();
      if (token == null || token.isEmpty) return;
      final response = await _api.dio.get('/api/auth/me');
      _user = User.fromJson(Map<String, dynamic>.from(response.data as Map));
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 401 || status == 404) {
        await _api.clearToken();
        _user = null;
      }
    } catch (_) {
      await _api.clearToken();
      _user = null;
    } finally {
      _isRestoring = false;
      notifyListeners();
    }
  }

  /// POST `/api/auth/login`
  Future<User> login(String email, String password) async {
    return _authenticate('/api/auth/login', {
      'email': email.trim(),
      'password': password,
    });
  }

  /// POST `/api/auth/register`
  Future<User> register(String name, String email, String password) async {
    return _authenticate('/api/auth/register', {
      'name': name.trim(),
      'email': email.trim(),
      'password': password,
    });
  }

  Future<User> _authenticate(String path, Map<String, dynamic> body) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _api.dio.post(path, data: body);
      final data = Map<String, dynamic>.from(response.data as Map);
      final token = data['token'] as String?;
      if (token == null || token.isEmpty) {
        throw Exception('The server did not return a login token.');
      }
      await _api.saveToken(token);
      final user = User.fromJson(
        Map<String, dynamic>.from(data['user'] as Map),
      );
      _user = user;
      return user;
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Clears the saved token and signs the user out.
  Future<void> logout() async {
    _user = null;
    notifyListeners();
    await _api.clearToken();
  }

  void _handleUnauthorized() {
    if (_user == null) return;
    _user = null;
    notifyListeners();
  }
}
