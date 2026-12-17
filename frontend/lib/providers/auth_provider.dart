import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../services/api_client.dart';

/// Thrown by [AuthProvider.login] when the account still needs email
/// verification. The UI routes straight to the Verify Email screen.
class EmailVerificationRequired implements Exception {
  const EmailVerificationRequired(this.email);

  final String email;

  @override
  String toString() => 'Please verify your email first';
}

/// Holds the signed-in user and the stored JWT session.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._api) {
    _api.onUnauthorized = _handleUnauthorized;
  }

  final ApiClient _api;
  User? _user;
  String? _pendingEmail;
  bool _isLoading = false;
  bool _isRestoring = false;

  User? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get isAdmin => _user?.role == UserRole.admin;
  bool get isLoading => _isLoading;
  bool get isRestoring => _isRestoring;

  /// Email waiting for OTP verification after registration.
  String? get pendingEmail => _pendingEmail;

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
  ///
  /// Throws [EmailVerificationRequired] when the backend answers 403 with
  /// `requiresVerification: true`.
  Future<User> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _api.dio.post(
        '/api/auth/login',
        data: {'email': email.trim(), 'password': password},
      );
      return await _completeAuthentication(response.data);
    } on DioException catch (error) {
      final data = error.response?.data;
      if (error.response?.statusCode == 403 &&
          data is Map &&
          data['requiresVerification'] == true) {
        final pendingEmail = data['email'];
        throw EmailVerificationRequired(
          pendingEmail is String && pendingEmail.isNotEmpty
              ? pendingEmail
              : email.trim(),
        );
      }
      throw Exception(_api.errorMessage(error));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// POST `/api/auth/register`
  ///
  /// Returns `true` when the backend asks for email verification and no token
  /// is issued yet. Returns `false` if the account was signed in immediately.
  Future<bool> register(String name, String email, String password) async {
    _isLoading = true;
    notifyListeners();
    final trimmedEmail = email.trim();
    try {
      final response = await _api.dio.post(
        '/api/auth/register',
        data: {
          'name': name.trim(),
          'email': trimmedEmail,
          'password': password,
        },
      );
      final data = Map<String, dynamic>.from(response.data as Map);
      if (data['requiresVerification'] == true) {
        final responseEmail = data['email'];
        _pendingEmail = responseEmail is String && responseEmail.isNotEmpty
            ? responseEmail
            : trimmedEmail;
        return true;
      }
      await _completeAuthentication(data);
      return false;
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// POST `/api/auth/verify-email`
  ///
  /// On success saves the returned JWT and signs the user in.
  Future<User> verifyEmail({
    required String email,
    required String code,
  }) async {
    try {
      final response = await _api.dio.post(
        '/api/auth/verify-email',
        data: {'email': email.trim(), 'code': code.trim()},
      );
      final user = await _completeAuthentication(response.data);
      _pendingEmail = null;
      notifyListeners();
      return user;
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    }
  }

  /// POST `/api/auth/resend-otp`
  Future<void> resendOtp({required String email}) async {
    try {
      await _api.dio.post(
        '/api/auth/resend-otp',
        data: {'email': email.trim()},
      );
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    }
  }

  Future<User> _completeAuthentication(Object? rawData) async {
    final data = Map<String, dynamic>.from(rawData as Map);
    final token = data['token'] as String?;
    if (token == null || token.isEmpty) {
      throw Exception('The server did not return a login token.');
    }
    await _api.saveToken(token);
    final user = User.fromJson(Map<String, dynamic>.from(data['user'] as Map));
    _user = user;
    return user;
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
