import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:frontend/services/api_client.dart';

/// In-memory stand-in for the Node backend so tests never hit the network.
class FakeBackend implements HttpClientAdapter {
  FakeBackend() {
    final now = DateTime.now().toUtc();
    String ago(int minutes) =>
        now.subtract(Duration(minutes: minutes)).toIso8601String();
    String dateFromNow(int days) {
      final day = DateTime.utc(
        now.year,
        now.month,
        now.day,
      ).add(Duration(days: days));
      final y = day.year.toString().padLeft(4, '0');
      final m = day.month.toString().padLeft(2, '0');
      final d = day.day.toString().padLeft(2, '0');
      return '$y-$m-$d';
    }

    final tomorrow = dateFromNow(1);
    final dayAfter = dateFromNow(2);

    users.addAll([
      {
        'id': 1,
        'name': 'Aarav Sharma',
        'email': 'aarav@example.com',
        'password': 'password123',
        'role': 'USER',
        'isEmailVerified': true,
        'createdAt': ago(600),
      },
      {
        'id': 2,
        'name': 'Admin User',
        'email': 'admin@bookmyslot.com',
        'password': 'admin123',
        'role': 'ADMIN',
        'isEmailVerified': true,
        'createdAt': ago(500),
      },
      {
        'id': 3,
        'name': 'Neha Verma',
        'email': 'neha@example.com',
        'password': 'password123',
        'role': 'USER',
        'isEmailVerified': true,
        'createdAt': ago(400),
      },
    ]);

    slots.addAll([
      {
        'id': 1,
        'date': tomorrow,
        'startTime': '09:00',
        'endTime': '10:00',
        'status': 'AVAILABLE',
      },
      {
        'id': 2,
        'date': tomorrow,
        'startTime': '11:00',
        'endTime': '12:00',
        'status': 'BOOKED',
      },
      {
        'id': 3,
        'date': tomorrow,
        'startTime': '14:00',
        'endTime': '15:00',
        'status': 'AVAILABLE',
      },
      {
        'id': 4,
        'date': dayAfter,
        'startTime': '16:00',
        'endTime': '17:00',
        'status': 'BOOKED',
      },
    ]);

    bookings.addAll([
      {
        'id': 1,
        'userId': 1,
        'slotId': 2,
        'status': 'CONFIRMED',
        'createdAt': ago(300),
      },
      {
        'id': 2,
        'userId': 1,
        'slotId': 3,
        'status': 'CANCELLED',
        'createdAt': ago(200),
      },
      {
        'id': 3,
        'userId': 3,
        'slotId': 4,
        'status': 'CONFIRMED',
        'createdAt': ago(100),
      },
    ]);
  }

  final List<Map<String, dynamic>> users = [];
  final List<Map<String, dynamic>> slots = [];
  final List<Map<String, dynamic>> bookings = [];
  final Map<String, int> tokens = {};
  final Map<String, String> otpCodes = {};
  final Map<String, String> resetCodes = {};
  final List<String> requests = [];

  static const String validOtp = '123456';

  /// Adds an unverified user for tests that start from the login screen.
  void addUnverifiedUser({
    required String name,
    required String email,
    required String password,
  }) {
    final normalized = email.trim().toLowerCase();
    users.add({
      'id': _nextUserId++,
      'name': name,
      'email': normalized,
      'password': password,
      'role': 'USER',
      'isEmailVerified': false,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    });
    otpCodes[normalized] = validOtp;
  }

  int _nextUserId = 4;
  int _nextSlotId = 5;
  int _nextBookingId = 4;
  int _tokenCounter = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add('${options.method} ${options.uri}');
    final body = await _readBody(requestStream);
    return _handle(options, body);
  }

  @override
  void close({bool force = false}) {}

  Future<Map<String, dynamic>> _readBody(Stream<Uint8List>? stream) async {
    if (stream == null) return {};
    final bytes = <int>[];
    await for (final chunk in stream) {
      bytes.addAll(chunk);
    }
    if (bytes.isEmpty) return {};
    final decoded = jsonDecode(utf8.decode(bytes));
    return decoded is Map<String, dynamic> ? decoded : {};
  }

  ResponseBody _json(int status, Object? data) => ResponseBody.fromString(
    jsonEncode(data),
    status,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );

  ResponseBody _error(int status, String message) =>
      _json(status, {'message': message});

  ResponseBody _validationError(List<Map<String, String>> errors) =>
      _json(400, {'message': 'Validation failed', 'errors': errors});

  Map<String, dynamic> _publicUser(Map<String, dynamic> user) => {
    'id': user['id'],
    'name': user['name'],
    'email': user['email'],
    'role': user['role'],
    'createdAt': user['createdAt'],
  };

  Map<String, dynamic> _slotJson(Map<String, dynamic> slot) => {
    ...slot,
    'date': '${slot['date']}T00:00:00.000Z',
    'hasBookings': bookings.any((b) => b['slotId'] == slot['id']),
  };

  Map<String, dynamic> _bookingJson(
    Map<String, dynamic> booking, {
    bool includeUser = false,
  }) {
    final slot = slots.where((s) => s['id'] == booking['slotId']).firstOrNull;
    final user = users.where((u) => u['id'] == booking['userId']).firstOrNull;
    return {
      ...booking,
      'slot': slot == null ? null : _slotJson(slot),
      if (includeUser && user != null) 'user': _publicUser(user),
    };
  }

  ResponseBody _handle(RequestOptions options, Map<String, dynamic> body) {
    final method = options.method;
    final path = options.uri.path;
    final query = options.uri.queryParameters;

    if (path == '/api/auth/register' && method == 'POST') {
      final name = (body['name'] as String? ?? '').trim();
      final email = (body['email'] as String? ?? '').trim().toLowerCase();
      final password = body['password'] as String? ?? '';
      final errors = <Map<String, String>>[];
      if (name.length < 2) {
        errors.add({
          'path': 'name',
          'message': 'Too small: expected string to have >=2 characters',
        });
      }
      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
        errors.add({'path': 'email', 'message': 'Invalid email address'});
      }
      if (password.length < 6) {
        errors.add({
          'path': 'password',
          'message': 'Too small: expected string to have >=6 characters',
        });
      }
      if (errors.isNotEmpty) return _validationError(errors);
      final existing = users.where((u) => u['email'] == email).firstOrNull;
      if (existing != null && existing['isEmailVerified'] == true) {
        return _error(409, 'Email already registered');
      }
      if (existing != null) {
        existing['name'] = name;
        existing['password'] = password;
      } else {
        users.add({
          'id': _nextUserId++,
          'name': name,
          'email': email,
          'password': password,
          'role': 'USER',
          'isEmailVerified': false,
          'createdAt': DateTime.now().toUtc().toIso8601String(),
        });
      }
      otpCodes[email] = validOtp;
      return _json(201, {
        'requiresVerification': true,
        'email': email,
        'message': 'Verification code sent to your email',
      });
    }

    if (path == '/api/auth/login' && method == 'POST') {
      final email = (body['email'] as String? ?? '').trim().toLowerCase();
      final password = body['password'] as String? ?? '';
      final user = users
          .where((u) => u['email'] == email && u['password'] == password)
          .firstOrNull;
      if (user == null) return _error(401, 'Invalid email or password');
      if (user['isEmailVerified'] != true) {
        return _json(403, {
          'message': 'Please verify your email first',
          'requiresVerification': true,
          'email': user['email'],
        });
      }
      final token = 'token-${_tokenCounter++}';
      tokens[token] = user['id'] as int;
      return _json(200, {'token': token, 'user': _publicUser(user)});
    }

    if (path == '/api/auth/verify-email' && method == 'POST') {
      final email = (body['email'] as String? ?? '').trim().toLowerCase();
      final code = (body['code'] as String? ?? '').trim();
      if (!RegExp(r'^\d{6}$').hasMatch(code)) {
        return _validationError([
          {'path': 'code', 'message': 'Code must be 6 digits'},
        ]);
      }
      final expected = otpCodes[email];
      if (expected == null || expected != code) {
        return _error(400, 'Invalid verification code');
      }
      final user = users.where((u) => u['email'] == email).firstOrNull;
      if (user == null) return _error(400, 'No account found for this email');
      otpCodes.remove(email);
      user['isEmailVerified'] = true;
      final token = 'token-${_tokenCounter++}';
      tokens[token] = user['id'] as int;
      return _json(200, {'token': token, 'user': _publicUser(user)});
    }

    if (path == '/api/auth/resend-otp' && method == 'POST') {
      final email = (body['email'] as String? ?? '').trim().toLowerCase();
      final user = users.where((u) => u['email'] == email).firstOrNull;
      if (user == null || user['isEmailVerified'] == true) {
        return _error(400, 'No unverified account found for this email');
      }
      otpCodes[email] = validOtp;
      return _json(200, {'message': 'Verification code resent'});
    }

    if (path == '/api/auth/forgot-password' && method == 'POST') {
      final email = (body['email'] as String? ?? '').trim().toLowerCase();
      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
        return _validationError([
          {'path': 'email', 'message': 'Invalid email address'},
        ]);
      }
      const genericMessage =
          'If an account exists with that email, a reset code has been sent.';
      final user = users.where((u) => u['email'] == email).firstOrNull;
      if (user != null) resetCodes[email] = validOtp;
      return _json(200, {'message': genericMessage});
    }

    if (path == '/api/auth/reset-password' && method == 'POST') {
      final email = (body['email'] as String? ?? '').trim().toLowerCase();
      final code = (body['code'] as String? ?? '').trim();
      final newPassword = body['newPassword'] as String? ?? '';
      final errors = <Map<String, String>>[];
      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
        errors.add({'path': 'email', 'message': 'Invalid email address'});
      }
      if (!RegExp(r'^\d{6}$').hasMatch(code)) {
        errors.add({'path': 'code', 'message': 'Code must be 6 digits'});
      }
      if (newPassword.length < 6) {
        errors.add({
          'path': 'newPassword',
          'message': 'Too small: expected string to have >=6 characters',
        });
      }
      if (errors.isNotEmpty) return _validationError(errors);
      final expected = resetCodes[email];
      if (expected == null) {
        return _error(400, 'Reset code is invalid or has expired');
      }
      if (expected != code) return _error(400, 'Invalid reset code');
      final user = users.where((u) => u['email'] == email).firstOrNull;
      if (user == null) return _error(400, 'No account found for this email');
      resetCodes.remove(email);
      user['password'] = newPassword;
      user['isEmailVerified'] = true;
      return _json(200, {
        'message': 'Password reset successful. Please sign in.',
      });
    }

    // Every route below requires a valid token.
    final header = options.headers.entries
        .where((e) => e.key.toLowerCase() == 'authorization')
        .map((e) => e.value?.toString())
        .firstOrNull;
    if (header == null) return _error(401, 'Authentication token missing');
    final token = header.startsWith('Bearer ') ? header.substring(7) : '';
    final userId = tokens[token];
    final user = users.where((u) => u['id'] == userId).firstOrNull;
    if (user == null) return _error(401, 'Invalid or expired token');

    if (path == '/api/auth/me' && method == 'GET') {
      return _json(200, _publicUser(user));
    }

    final isAdmin = user['role'] == 'ADMIN';

    if (path == '/api/recommendations/slots' && method == 'GET') {
      final limit = int.tryParse(query['limit'] ?? '5') ?? 5;
      String bucketOf(String time) {
        if (time.compareTo('12:00') < 0) return 'MORNING';
        if (time.compareTo('17:00') < 0) return 'AFTERNOON';
        return 'EVENING';
      }

      final counts = {'MORNING': 0, 'AFTERNOON': 0, 'EVENING': 0};
      for (final booking in bookings) {
        if (booking['userId'] != user['id'] ||
            booking['status'] == 'CANCELLED') {
          continue;
        }
        final slot = slots
            .where((s) => s['id'] == booking['slotId'])
            .firstOrNull;
        if (slot == null) continue;
        final bucket = bucketOf(slot['startTime'] as String);
        counts[bucket] = counts[bucket]! + 1;
      }
      String? preferredTimeBucket;
      var topCount = 0;
      for (final bucket in const ['MORNING', 'AFTERNOON', 'EVENING']) {
        if (counts[bucket]! > topCount) {
          topCount = counts[bucket]!;
          preferredTimeBucket = bucket;
        }
      }

      final now = DateTime.now().toUtc();
      final today = DateTime.utc(now.year, now.month, now.day);
      final available =
          slots.where((slot) {
            if (slot['status'] != 'AVAILABLE') return false;
            final date = DateTime.parse('${slot['date']}T00:00:00.000Z');
            return !date.isBefore(today);
          }).toList()..sort((a, b) {
            final byDate = (a['date'] as String).compareTo(b['date'] as String);
            return byDate != 0
                ? byDate
                : (a['startTime'] as String).compareTo(
                    b['startTime'] as String,
                  );
          });

      final availableByDate = <String, int>{};
      for (final slot in available) {
        final date = slot['date'] as String;
        availableByDate[date] = (availableByDate[date] ?? 0) + 1;
      }
      final recommendations = <Map<String, dynamic>>[];
      for (var index = 0; index < available.length; index++) {
        final slot = available[index];
        final slotDate = slot['date'] as String;
        final daysAway = DateTime.parse('${slotDate}T00:00:00.000Z')
            .difference(today)
            .inDays;
        final recencyScore = 15 / (1 + daysAway) + (index == 0 ? 10 : 0);
        final bucketBonus =
            preferredTimeBucket != null &&
                bucketOf(slot['startTime'] as String) == preferredTimeBucket
            ? 30
            : 0;
        final lessBusyBonus = available.isNotEmpty
            ? 15 * (availableByDate[slotDate]! / available.length)
            : 0;
        final score = recencyScore + bucketBonus + lessBusyBonus;
        var reason = 'Available soon';
        if (bucketBonus > 0) {
          reason =
              'Matches your usual ${preferredTimeBucket!.toLowerCase()} preference';
        } else if (index == 0) {
          reason = 'Earliest available';
        } else if (lessBusyBonus > recencyScore) {
          reason = 'Less busy day';
        }
        recommendations.add({
          ..._slotJson(slot),
          'score': (score * 100).round() / 100,
          'reason': reason,
        });
      }
      recommendations.sort((a, b) {
        final byScore = (b['score'] as num).compareTo(a['score'] as num);
        if (byScore != 0) return byScore;
        final byDate = (a['date'] as String).compareTo(b['date'] as String);
        return byDate != 0
            ? byDate
            : (a['startTime'] as String).compareTo(b['startTime'] as String);
      });
      return _json(200, {
        'preferredTimeBucket': preferredTimeBucket,
        'recommendations': recommendations.take(limit).toList(),
      });
    }

    if (path == '/api/slots' && method == 'GET') {
      final status = query['status'];
      if (status != null && !['AVAILABLE', 'BOOKED', 'ALL'].contains(status)) {
        return _error(400, 'status must be AVAILABLE, BOOKED, or ALL');
      }
      final date = query['date'];
      if (date != null && !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date)) {
        return _error(400, 'date must be YYYY-MM-DD');
      }
      var result = slots.where((slot) {
        final wantedStatus = status ?? 'AVAILABLE';
        if (wantedStatus != 'ALL' && slot['status'] != wantedStatus) {
          return false;
        }
        if (date != null && slot['date'] != date) return false;
        return true;
      }).toList();
      result.sort((a, b) {
        final byDate = (a['date'] as String).compareTo(b['date'] as String);
        return byDate != 0
            ? byDate
            : (a['startTime'] as String).compareTo(b['startTime'] as String);
      });
      return _json(200, result.map(_slotJson).toList());
    }

    if (path == '/api/slots' && method == 'POST') {
      if (!isAdmin) return _error(403, 'Admin access required');
      final date = body['date'] as String? ?? '';
      final startTime = body['startTime'] as String? ?? '';
      final endTime = body['endTime'] as String? ?? '';
      final errors = <Map<String, String>>[];
      if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date)) {
        errors.add({'path': 'date', 'message': 'Date must be YYYY-MM-DD'});
      }
      if (!RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(startTime)) {
        errors.add({'path': 'startTime', 'message': 'Time must be HH:MM'});
      }
      if (!RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(endTime)) {
        errors.add({'path': 'endTime', 'message': 'Time must be HH:MM'});
      }
      if (errors.isNotEmpty) return _validationError(errors);
      if (endTime.compareTo(startTime) <= 0) {
        return _error(400, 'endTime must be after startTime');
      }
      final slot = {
        'id': _nextSlotId++,
        'date': date,
        'startTime': startTime,
        'endTime': endTime,
        'status': 'AVAILABLE',
      };
      slots.add(slot);
      return _json(201, _slotJson(slot));
    }

    if (path.startsWith('/api/slots/') && method == 'PATCH') {
      if (!isAdmin) return _error(403, 'Admin access required');
      final id = int.tryParse(path.split('/').last);
      if (id == null || id <= 0) return _error(400, 'Invalid slot id');
      final slot = slots.where((s) => s['id'] == id).firstOrNull;
      if (slot == null) return _error(404, 'Slot not found');
      if (slot['status'] == 'BOOKED') {
        return _error(409, 'Cannot update a booked slot');
      }
      final date = body['date'] as String? ?? slot['date'] as String;
      final startTime =
          body['startTime'] as String? ?? slot['startTime'] as String;
      final endTime = body['endTime'] as String? ?? slot['endTime'] as String;
      final errors = <Map<String, String>>[];
      if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date)) {
        errors.add({'path': 'date', 'message': 'Date must be YYYY-MM-DD'});
      }
      if (!RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(startTime)) {
        errors.add({'path': 'startTime', 'message': 'Time must be HH:MM'});
      }
      if (!RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(endTime)) {
        errors.add({'path': 'endTime', 'message': 'Time must be HH:MM'});
      }
      if (errors.isNotEmpty) return _validationError(errors);
      if (endTime.compareTo(startTime) <= 0) {
        return _error(400, 'endTime must be after startTime');
      }
      slot['date'] = date;
      slot['startTime'] = startTime;
      slot['endTime'] = endTime;
      return _json(200, _slotJson(slot));
    }

    if (path.startsWith('/api/slots/') && method == 'DELETE') {
      if (!isAdmin) return _error(403, 'Admin access required');
      final id = int.tryParse(path.split('/').last);
      if (id == null || id <= 0) return _error(400, 'Invalid slot id');
      final slot = slots.where((s) => s['id'] == id).firstOrNull;
      if (slot == null) return _error(404, 'Slot not found');
      if (bookings.any((b) => b['slotId'] == id)) {
        return _error(409, 'Cannot delete a slot with existing bookings');
      }
      slots.remove(slot);
      return _json(200, {'message': 'Slot deleted successfully'});
    }

    if (path == '/api/bookings/my' && method == 'GET') {
      final filter = query['filter'];
      if (filter != null && filter != 'upcoming' && filter != 'history') {
        return _error(400, 'filter must be upcoming or history');
      }
      final today = DateTime.now().toUtc();
      final todayDate = DateTime.utc(today.year, today.month, today.day);
      final result =
          bookings.where((b) {
            if (b['userId'] != user['id']) return false;
            if (filter == 'upcoming') {
              if (b['status'] != 'CONFIRMED') return false;
              final slot = slots
                  .where((s) => s['id'] == b['slotId'])
                  .firstOrNull;
              if (slot == null) return false;
              final date = DateTime.parse('${slot['date']}T00:00:00.000Z');
              return !date.isBefore(todayDate);
            }
            return true;
          }).toList()..sort(
            (a, b) =>
                (b['createdAt'] as String).compareTo(a['createdAt'] as String),
          );
      return _json(200, result.map(_bookingJson).toList());
    }

    if (path == '/api/bookings' && method == 'GET') {
      if (!isAdmin) return _error(403, 'Admin access required');
      final result = [...bookings]
        ..sort(
          (a, b) =>
              (b['createdAt'] as String).compareTo(a['createdAt'] as String),
        );
      return _json(
        200,
        result.map((b) => _bookingJson(b, includeUser: true)).toList(),
      );
    }

    if (path == '/api/bookings' && method == 'POST') {
      final slotId = body['slotId'];
      if (slotId is! int || slotId <= 0) {
        return _validationError([
          {
            'path': 'slotId',
            'message':
                'Invalid input: expected number, received ${slotId.runtimeType}',
          },
        ]);
      }
      final slot = slots.where((s) => s['id'] == slotId).firstOrNull;
      if (slot == null) return _error(404, 'Slot not found');
      if (slot['status'] != 'AVAILABLE') {
        return _error(409, 'Slot is already booked');
      }
      slot['status'] = 'BOOKED';
      final booking = {
        'id': _nextBookingId++,
        'userId': user['id'],
        'slotId': slotId,
        'status': 'CONFIRMED',
        'createdAt': DateTime.now().toUtc().toIso8601String(),
      };
      bookings.add(booking);
      return _json(201, _bookingJson(booking));
    }

    if (path.startsWith('/api/bookings/') &&
        path.endsWith('/cancel') &&
        method == 'PATCH') {
      final segments = path.split('/');
      final id = int.tryParse(segments[segments.length - 2]);
      if (id == null || id <= 0) return _error(400, 'Invalid booking id');
      final booking = bookings.where((b) => b['id'] == id).firstOrNull;
      if (booking == null) return _error(404, 'Booking not found');
      if (booking['userId'] != user['id'] && !isAdmin) {
        return _error(403, 'You can only cancel your own bookings');
      }
      if (booking['status'] != 'CONFIRMED') {
        return _error(400, 'Booking is already cancelled');
      }
      final slot = slots.where((s) => s['id'] == booking['slotId']).firstOrNull;
      slot?['status'] = 'AVAILABLE';
      booking['status'] = 'CANCELLED';
      return _json(200, _bookingJson(booking));
    }

    return _error(404, 'Not found');
  }
}

/// Builds an [ApiClient] backed by [backend] with empty secure storage.
ApiClient testApiClient(FakeBackend backend) {
  FlutterSecureStorage.setMockInitialValues({});
  return testApiClientKeepingStorage(backend);
}

/// Builds an [ApiClient] backed by [backend] without resetting mock storage.
ApiClient testApiClientKeepingStorage(FakeBackend backend) {
  final dio = Dio()..httpClientAdapter = backend;
  return ApiClient(dio: dio, baseUrl: 'http://fake.local');
}
