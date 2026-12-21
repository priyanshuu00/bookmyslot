import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Single HTTP client for the BookMySlot API.
///
/// Stores the JWT in secure storage and attaches it to every request.
class ApiClient {
  ApiClient({
    Dio? dio,
    this.storage = const FlutterSecureStorage(),
    String? baseUrl,
  }) : dio = dio ?? Dio() {
    this.dio.options
      ..baseUrl = baseUrl ?? defaultBaseUrl
      // Render free-tier services can take a while to wake up.
      ..connectTimeout = const Duration(seconds: 45)
      ..receiveTimeout = const Duration(seconds: 45)
      ..sendTimeout = const Duration(seconds: 45);
    this.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await readToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final path = error.requestOptions.path;
          // A wrong current password on change-password is a 401 too, but it
          // must surface as a form error rather than signing the user out.
          final isAuthAttempt =
              path.endsWith('/api/auth/login') ||
              path.endsWith('/api/auth/register') ||
              path.endsWith('/api/auth/change-password');
          if (error.response?.statusCode == 401 && !isAuthAttempt) {
            await clearToken();
            onUnauthorized?.call();
          }
          handler.next(error);
        },
      ),
    );
  }

  static const String _tokenKey = 'auth_token';
  static const String _envBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  /// `API_BASE_URL` when provided, otherwise the local development server.
  static String get defaultBaseUrl {
    if (_envBaseUrl.isNotEmpty) return _envBaseUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000';
    }
    return 'http://localhost:3000';
  }

  final FlutterSecureStorage storage;
  final Dio dio;

  /// Called after a request fails with 401 so the app can sign out.
  VoidCallback? onUnauthorized;

  Future<void> saveToken(String token) =>
      storage.write(key: _tokenKey, value: token);

  Future<String?> readToken() => storage.read(key: _tokenKey);

  Future<void> clearToken() => storage.delete(key: _tokenKey);

  /// Turns a [DioException] into a short message safe to show to users.
  String errorMessage(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'The server took too long to respond. Please try again.';
      case DioExceptionType.connectionError:
        return 'Could not reach the server. Check your connection and try again.';
      case DioExceptionType.cancel:
        return 'The request was cancelled.';
      default:
        break;
    }

    final data = error.response?.data;
    if (data is Map) {
      final details = _validationMessage(data['errors']);
      if (details != null) return details;
      final message = data['message'];
      if (message is String && message.trim().isNotEmpty) {
        return message.trim();
      }
    }

    final code = error.response?.statusCode;
    if (code == null) return 'Something went wrong. Please try again.';

    return switch (code) {
      400 => 'The request was invalid. Please check your input.',
      401 => 'Your session has expired. Please sign in again.',
      403 => 'You do not have permission to do that.',
      404 => 'The requested item was not found.',
      409 => 'That action conflicts with the current data. Please refresh and try again.',
      >= 500 => 'The server ran into a problem. Please try again later.',
      _ => 'Something went wrong. Please try again.',
    };
  }

  String? _validationMessage(Object? errors) {
    if (errors is! List || errors.isEmpty) return null;
    final messages = errors
        .map((item) {
          if (item is Map) {
            final field = item['path']?.toString() ?? '';
            final message = item['message']?.toString() ?? '';
            if (message.isEmpty) return '';
            return field.isEmpty ? _capitalize(message) : '$field: $message';
          }
          return item.toString();
        })
        .where((message) => message.trim().isNotEmpty)
        .toList();
    return messages.isEmpty ? null : messages.join('. ');
  }

  String _capitalize(String value) {
    final text = value.trim();
    if (text.isEmpty) return text;
    return text.substring(0, 1).toUpperCase() + text.substring(1);
  }
}
