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
      {
        'id': 4,
        'name': 'Maya Kapoor',
        'email': 'maya@glowsalon.com',
        'password': 'password123',
        'role': 'ADMIN',
        'isEmailVerified': true,
        'createdAt': ago(450),
      },
      {
        'id': 5,
        'name': 'Rohan Mehta',
        'email': 'rohan@peakfitness.com',
        'password': 'password123',
        'role': 'ADMIN',
        'isEmailVerified': true,
        'createdAt': ago(420),
      },
    ]);

    organizations.addAll([
      {
        'id': 1,
        'name': 'City Care Clinic',
        'category': 'CLINIC',
        'description': 'Neighborhood clinic for everyday care.',
        'city': 'Mumbai',
        'address': '12 MG Road',
        'phone': '+91 98765 43210',
        'ownerId': 2,
        'workingHours': {
          'mon': {'enabled': true, 'open': '09:00', 'close': '18:00'},
          'tue': {'enabled': true, 'open': '09:00', 'close': '18:00'},
          'wed': {'enabled': true, 'open': '09:00', 'close': '18:00'},
          'thu': {'enabled': true, 'open': '09:00', 'close': '18:00'},
          'fri': {'enabled': true, 'open': '09:00', 'close': '18:00'},
          'sat': {'enabled': true, 'open': '10:00', 'close': '14:00'},
          'sun': {'enabled': false, 'open': '10:00', 'close': '14:00'},
        },
        'defaultSlotDuration': 30,
        'advanceBookingDays': 30,
        'cancellationCutoffHours': 24,
        'cancellationPolicyNote':
            'Please reschedule at least a day in advance.',
        'notifyOnNewBooking': true,
        'notifyOnCancellation': true,
        'businessCode': 'CITYCARE-4821',
        'createdAt': ago(380),
        'updatedAt': ago(380),
      },
      {
        'id': 2,
        'name': 'Glow Salon & Spa',
        'category': 'SALON',
        'description': 'Hair, skin, and spa appointments.',
        'city': 'Pune',
        'address': '45 FC Road',
        'phone': '+91 91234 56789',
        'ownerId': 4,
        'workingHours': null,
        'defaultSlotDuration': 30,
        'advanceBookingDays': 30,
        'cancellationCutoffHours': 0,
        'cancellationPolicyNote': null,
        'notifyOnNewBooking': true,
        'notifyOnCancellation': true,
        'businessCode': 'GLOWSALON-2043',
        'createdAt': ago(360),
        'updatedAt': ago(360),
      },
      {
        'id': 3,
        'name': 'Peak Fitness Studio',
        'category': 'FITNESS',
        'description': 'Personal training and group classes.',
        'city': 'Mumbai',
        'address': '8 Hill Road',
        'phone': '+91 99887 76655',
        'ownerId': 5,
        'workingHours': null,
        'defaultSlotDuration': 30,
        'advanceBookingDays': 30,
        'cancellationCutoffHours': 0,
        'cancellationPolicyNote': null,
        'notifyOnNewBooking': true,
        'notifyOnCancellation': true,
        'businessCode': 'PEAKFITN-1188',
        'createdAt': ago(340),
        'updatedAt': ago(340),
      },
    ]);

    slots.addAll([
      {
        'id': 1,
        'organizationId': 1,
        'date': tomorrow,
        'startTime': '09:00',
        'endTime': '10:00',
        'mode': 'IN_PERSON',
        'status': 'AVAILABLE',
      },
      {
        'id': 2,
        'organizationId': 1,
        'date': tomorrow,
        'startTime': '11:00',
        'endTime': '12:00',
        'mode': 'IN_PERSON',
        'status': 'BOOKED',
      },
      {
        'id': 3,
        'organizationId': 1,
        'date': tomorrow,
        'startTime': '14:00',
        'endTime': '15:00',
        'mode': 'IN_PERSON',
        'status': 'AVAILABLE',
      },
      {
        'id': 4,
        'organizationId': 1,
        'date': dayAfter,
        'startTime': '16:00',
        'endTime': '17:00',
        'mode': 'IN_PERSON',
        'status': 'BOOKED',
      },
    ]);

    bookings.addAll([
      {
        'id': 1,
        'userId': 1,
        'slotId': 2,
        'status': 'CONFIRMED',
        'qrToken': 'qr-1',
        'createdAt': ago(300),
      },
      {
        'id': 2,
        'userId': 1,
        'slotId': 3,
        'status': 'CANCELLED',
        'qrToken': null,
        'createdAt': ago(200),
      },
      {
        'id': 3,
        'userId': 3,
        'slotId': 4,
        'status': 'CONFIRMED',
        'qrToken': 'qr-3',
        'createdAt': ago(100),
      },
    ]);
  }

  final List<Map<String, dynamic>> users = [];
  final List<Map<String, dynamic>> organizations = [];
  final List<Map<String, dynamic>> slots = [];
  final List<Map<String, dynamic>> bookings = [];
  final List<Map<String, dynamic>> blockedDates = [];
  final Map<String, int> tokens = {};
  final Map<int, String> meetingUrls = {};
  final Map<int, ({DateTime unlockAt, DateTime expiresAt})> meetingWindows = {};
  final Map<String, String> otpCodes = {};
  final Map<String, String> resetCodes = {};
  final List<String> requests = [];
  int _nextBusinessCode = 5000;

  static const String validOtp = '123456';
  static const int noShowWarningThreshold = 2;
  static const int noShowFlagThreshold = 3;
  static const List<String> organizationCategories = [
    'CLINIC',
    'SALON',
    'CONSULTING',
    'FITNESS',
    'EDUCATION',
    'OTHER',
  ];
  static const Map<String, String> _statusStatKeys = {
    'CONFIRMED': 'confirmed',
    'CHECKED_IN': 'checkedIn',
    'COMPLETED': 'completed',
    'CANCELLED': 'cancelled',
    'NO_SHOW': 'noShows',
  };

  /// Overrides the default 5-minute meeting window for deterministic tests.
  void setMeetingWindow(
    int bookingId, {
    required DateTime unlockAt,
    required DateTime expiresAt,
  }) {
    meetingWindows[bookingId] = (unlockAt: unlockAt, expiresAt: expiresAt);
  }

  String _meetingUrlFor(int bookingId) => meetingUrls.putIfAbsent(
    bookingId,
    () => 'https://meet.jit.si/BookMySlot-test-$bookingId',
  );

  ({DateTime unlockAt, DateTime expiresAt}) _defaultMeetingWindow(
    Map<String, dynamic> slot,
  ) {
    const offset = Duration(minutes: 330);
    final date = slot['date'] as String;
    final start = DateTime.parse('${date}T${slot['startTime']}:00.000Z')
        .subtract(offset);
    final end = DateTime.parse('${date}T${slot['endTime']}:00.000Z')
        .subtract(offset);
    return (
      unlockAt: start.subtract(const Duration(minutes: 5)),
      expiresAt: end.add(const Duration(minutes: 15)),
    );
  }

  bool _canAccessMeeting(
    Map<String, dynamic> booking,
    Map<String, dynamic> slot,
    Map<String, dynamic> user,
  ) {
    if (booking['userId'] == user['id']) return true;
    if (user['role'] != 'ADMIN') return false;
    final org = organizations
        .where((organization) => organization['ownerId'] == user['id'])
        .firstOrNull;
    return org != null && org['id'] == slot['organizationId'];
  }

  ResponseBody _meetingResponse(
    Map<String, dynamic> booking,
    Map<String, dynamic> slot,
  ) {
    final now = DateTime.now().toUtc();
    final window = meetingWindows[booking['id']] ?? _defaultMeetingWindow(slot);
    final unlockAt = window.unlockAt.toUtc();
    final expiresAt = window.expiresAt.toUtc();
    if (now.isBefore(unlockAt)) {
      return _json(200, {
        'unlocked': false,
        'status': 'LOCKED',
        'unlockAt': unlockAt.toIso8601String(),
        'unlocksInSeconds': (unlockAt.difference(now).inMilliseconds / 1000)
            .ceil(),
        'meetingUrl': null,
        'message': 'Meeting link unlocks 5 minutes before the appointment.',
      });
    }
    if (now.isAfter(expiresAt)) {
      return _json(200, {
        'unlocked': false,
        'status': 'EXPIRED',
        'unlockAt': unlockAt.toIso8601String(),
        'expiresAt': expiresAt.toIso8601String(),
        'unlocksInSeconds': 0,
        'meetingUrl': null,
        'message': 'This online session window has ended.',
      });
    }
    return _json(200, {
      'unlocked': true,
      'status': 'UNLOCKED',
      'unlockAt': unlockAt.toIso8601String(),
      'expiresAt': expiresAt.toIso8601String(),
      'unlocksInSeconds': 0,
      'meetingUrl': _meetingUrlFor(booking['id'] as int),
    });
  }

  static double _percent(int part, int total) =>
      total == 0 ? 0 : (part / total * 10000).round() / 100;

  String _attendanceFlag(int noShows) {
    if (noShows >= noShowFlagThreshold) return 'FLAGGED';
    if (noShows >= noShowWarningThreshold) return 'WARNING';
    return 'NORMAL';
  }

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

  /// Adds an admin account with no organization for onboarding tests.
  void addAdminWithoutOrganization({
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
      'role': 'ADMIN',
      'isEmailVerified': true,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    });
  }

  int _nextUserId = 6;
  int _nextSlotId = 5;
  int _nextBookingId = 4;
  int _nextOrganizationId = 4;
  int _nextBlockedDateId = 1;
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

  Map<String, dynamic> _organizationSummary(Map<String, dynamic> org) => {
    'id': org['id'],
    'name': org['name'],
    'category': org['category'],
    'city': org['city'],
    'address': org['address'],
  };

  int _countAvailableSlots(int organizationId) {
    final now = DateTime.now().toUtc();
    final today =
        '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
    return slots.where((slot) {
      return slot['organizationId'] == organizationId &&
          slot['status'] == 'AVAILABLE' &&
          (slot['date'] as String).compareTo(today) >= 0;
    }).length;
  }

  List<Map<String, dynamic>> _blockedDatesFor(int organizationId) =>
      blockedDates
          .where((item) => item['organizationId'] == organizationId)
          .map((item) => Map<String, dynamic>.from(item))
          .toList()
        ..sort((a, b) => (a['date'] as String).compareTo(b['date'] as String));

  String _generateBusinessCode(String name) {
    final prefix = name.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toUpperCase();
    final safePrefix = prefix.isEmpty
        ? 'BMS'
        : prefix.substring(0, prefix.length > 8 ? 8 : prefix.length);
    while (true) {
      final code =
          '$safePrefix-${(_nextBusinessCode++).toString().padLeft(4, '0')}';
      if (!organizations.any((org) => org['businessCode'] == code)) {
        return code;
      }
    }
  }

  Map<String, dynamic> _organizationJson(Map<String, dynamic> org) => {
    'id': org['id'],
    'name': org['name'],
    'category': org['category'],
    'description': org['description'],
    'city': org['city'],
    'address': org['address'],
    'phone': org['phone'],
    'workingHours': org['workingHours'],
    'defaultSlotDuration': org['defaultSlotDuration'] ?? 30,
    'advanceBookingDays': org['advanceBookingDays'] ?? 30,
    'cancellationCutoffHours': org['cancellationCutoffHours'] ?? 0,
    'cancellationPolicyNote': org['cancellationPolicyNote'],
    'businessCode': org['businessCode'],
    'availableSlotsCount': _countAvailableSlots(org['id'] as int),
  };

  Map<String, dynamic> _myOrganizationJson(Map<String, dynamic> org) => {
    ...org,
    'workingHours': org['workingHours'],
    'defaultSlotDuration': org['defaultSlotDuration'] ?? 30,
    'advanceBookingDays': org['advanceBookingDays'] ?? 30,
    'cancellationCutoffHours': org['cancellationCutoffHours'] ?? 0,
    'cancellationPolicyNote': org['cancellationPolicyNote'],
    'notifyOnNewBooking': org['notifyOnNewBooking'] ?? true,
    'notifyOnCancellation': org['notifyOnCancellation'] ?? true,
    'blockedDates': _blockedDatesFor(org['id'] as int),
  };

  Map<String, dynamic> _publicUser(Map<String, dynamic> user) {
    final org = organizations
        .where((organization) => organization['ownerId'] == user['id'])
        .firstOrNull;
    return {
      'id': user['id'],
      'name': user['name'],
      'email': user['email'],
      'role': user['role'],
      'createdAt': user['createdAt'],
      'emailNotifications': user['emailNotifications'] ?? true,
      if (org != null) 'organization': _organizationSummary(org),
    };
  }

  Map<String, dynamic> _slotJson(Map<String, dynamic> slot) {
    final org = organizations
        .where((organization) => organization['id'] == slot['organizationId'])
        .firstOrNull;
    return {
      ...slot,
      'date': '${slot['date']}T00:00:00.000Z',
      'hasBookings': bookings.any((b) => b['slotId'] == slot['id']),
      if (org != null) 'organization': _organizationSummary(org),
    };
  }

  Map<String, dynamic> _bookingJson(
    Map<String, dynamic> booking, {
    bool includeUser = false,
  }) {
    final slot = slots.where((s) => s['id'] == booking['slotId']).firstOrNull;
    final user = users.where((u) => u['id'] == booking['userId']).firstOrNull;
    return {
      ...booking,
      'isOnline': slot?['mode'] == 'ONLINE',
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

    if (path == '/api/auth/me' && method == 'PATCH') {
      final name = body['name'];
      if (name is! String || name.trim().length < 2) {
        return _validationError([
          {'path': 'name', 'message': 'Name must be at least 2 characters'},
        ]);
      }
      user['name'] = name.trim();
      return _json(200, {'user': _publicUser(user)});
    }

    if (path == '/api/auth/change-password' && method == 'POST') {
      final current = body['currentPassword'];
      final next = body['newPassword'];
      final errors = <Map<String, String>>[];
      if (current is! String || current.isEmpty) {
        errors.add({
          'path': 'currentPassword',
          'message': 'Current password is required',
        });
      }
      if (next is! String || next.length < 6) {
        errors.add({
          'path': 'newPassword',
          'message': 'New password must be at least 6 characters',
        });
      }
      if (errors.isNotEmpty) return _validationError(errors);
      if (user['password'] != current) {
        return _error(401, 'Current password is incorrect');
      }
      user['password'] = next;
      return _json(200, {'message': 'Password updated'});
    }

    if (path == '/api/auth/preferences' && method == 'PATCH') {
      final enabled = body['emailNotifications'];
      if (enabled is! bool) {
        return _validationError([
          {'path': 'emailNotifications', 'message': 'Expected boolean'},
        ]);
      }
      user['emailNotifications'] = enabled;
      return _json(200, {'user': _publicUser(user)});
    }

    final isAdmin = user['role'] == 'ADMIN';

    if (path == '/api/organizations' && method == 'GET') {
      final q = query['q']?.trim().toLowerCase();
      final category = query['category'];
      final city = query['city']?.trim().toLowerCase();
      if (category != null && !organizationCategories.contains(category)) {
        return _validationError([
          {
            'path': 'category',
            'message':
                'Invalid option: expected one of ${organizationCategories.map((c) => '"$c"').join('|')}',
          },
        ]);
      }
      final result =
          organizations.where((org) {
            if (category != null && org['category'] != category) return false;
            if (city != null &&
                city.isNotEmpty &&
                (org['city'] as String).toLowerCase() != city) {
              return false;
            }
            if (q != null && q.isNotEmpty) {
              final haystack = [
                org['name'],
                org['description'],
                org['city'],
                org['businessCode'],
              ].whereType<String>().join(' ').toLowerCase();
              if (!haystack.contains(q)) return false;
            }
            return true;
          }).toList()..sort(
            (a, b) => ((b['createdAt'] as String?) ?? '').compareTo(
              (a['createdAt'] as String?) ?? '',
            ),
          );
      return _json(200, {
        'organizations': result.map(_organizationJson).toList(),
      });
    }

    if (path == '/api/organizations/me' && method == 'GET') {
      if (!isAdmin) return _error(403, 'Admin access required');
      final organization = organizations
          .where((org) => org['ownerId'] == user['id'])
          .firstOrNull;
      if (organization == null) {
        return _error(404, 'Organization not found');
      }
      return _json(200, {'organization': _myOrganizationJson(organization)});
    }

    if (path == '/api/organizations/me/blocked-dates' && method == 'GET') {
      if (!isAdmin) return _error(403, 'Admin access required');
      final organization = organizations
          .where((org) => org['ownerId'] == user['id'])
          .firstOrNull;
      if (organization == null) {
        return _error(403, 'Please create your organization profile first');
      }
      return _json(200, {
        'blockedDates': _blockedDatesFor(organization['id'] as int),
      });
    }

    if (path == '/api/organizations/me/blocked-dates' && method == 'POST') {
      if (!isAdmin) return _error(403, 'Admin access required');
      final organization = organizations
          .where((org) => org['ownerId'] == user['id'])
          .firstOrNull;
      if (organization == null) {
        return _error(403, 'Please create your organization profile first');
      }
      final date = (body['date'] as String? ?? '').trim();
      final reasonRaw = body['reason'];
      final errors = <Map<String, String>>[];
      if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date)) {
        errors.add({'path': 'date', 'message': 'Date must be YYYY-MM-DD'});
      }
      if (reasonRaw != null &&
          (reasonRaw is! String || reasonRaw.trim().length > 200)) {
        errors.add({
          'path': 'reason',
          'message': 'Reason must be at most 200 characters',
        });
      }
      if (errors.isNotEmpty) return _validationError(errors);
      final organizationId = organization['id'] as int;
      if (blockedDates.any(
        (item) =>
            item['organizationId'] == organizationId && item['date'] == date,
      )) {
        return _error(409, 'This date is already blocked');
      }
      final reason = reasonRaw is String && reasonRaw.trim().isNotEmpty
          ? reasonRaw.trim()
          : null;
      final blockedDate = {
        'id': _nextBlockedDateId++,
        'organizationId': organizationId,
        'date': date,
        'reason': reason,
        'createdAt': DateTime.now().toUtc().toIso8601String(),
      };
      blockedDates.add(blockedDate);
      return _json(201, {'blockedDate': blockedDate});
    }

    if (path.startsWith('/api/organizations/me/blocked-dates/') &&
        method == 'DELETE') {
      if (!isAdmin) return _error(403, 'Admin access required');
      final organization = organizations
          .where((org) => org['ownerId'] == user['id'])
          .firstOrNull;
      if (organization == null) {
        return _error(403, 'Please create your organization profile first');
      }
      final id = int.tryParse(path.split('/').last);
      if (id == null || id <= 0) {
        return _error(400, 'Invalid blocked date id');
      }
      final index = blockedDates.indexWhere(
        (item) =>
            item['id'] == id && item['organizationId'] == organization['id'],
      );
      if (index == -1) return _error(404, 'Blocked date not found');
      blockedDates.removeAt(index);
      return _json(200, {'message': 'Blocked date removed'});
    }

    if (path == '/api/organizations/me' && method == 'PATCH') {
      if (!isAdmin) return _error(403, 'Admin access required');
      final organization = organizations
          .where((org) => org['ownerId'] == user['id'])
          .firstOrNull;
      if (organization == null) {
        return _error(403, 'Please create your organization profile first');
      }
      final errors = <Map<String, String>>[];
      final name = (body['name'] as String? ?? '').trim();
      final category = body['category'] as String? ?? '';
      final description = (body['description'] as String? ?? '').trim();
      final city = (body['city'] as String? ?? '').trim();
      final address = (body['address'] as String? ?? '').trim();
      final phone = (body['phone'] as String? ?? '').trim();
      if (body.containsKey('name') && name.length < 2) {
        errors.add({
          'path': 'name',
          'message': 'Too small: expected string to have >=2 characters',
        });
      }
      if (body.containsKey('category') &&
          !organizationCategories.contains(category)) {
        errors.add({
          'path': 'category',
          'message':
              'Invalid option: expected one of ${organizationCategories.map((c) => '"$c"').join('|')}',
        });
      }
      if (body.containsKey('city') && city.isEmpty) {
        errors.add({
          'path': 'city',
          'message': 'Too small: expected string to have >=1 characters',
        });
      }
      if (body.containsKey('address') && address.isEmpty) {
        errors.add({
          'path': 'address',
          'message': 'Too small: expected string to have >=1 characters',
        });
      }

      Map<String, dynamic>? workingHoursUpdate;
      if (body.containsKey('workingHours')) {
        final raw = body['workingHours'];
        if (raw is! Map) {
          errors.add({'path': 'workingHours', 'message': 'Expected object'});
        } else {
          final normalized = <String, dynamic>{};
          final timePattern = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');
          for (final entry in raw.entries) {
            final key = entry.key.toString();
            if (![
              'mon',
              'tue',
              'wed',
              'thu',
              'fri',
              'sat',
              'sun',
            ].contains(key)) {
              errors.add({
                'path': 'workingHours.$key',
                'message': 'Invalid day key',
              });
              continue;
            }
            final value = entry.value;
            if (value is! Map) {
              errors.add({
                'path': 'workingHours.$key',
                'message': 'Expected object',
              });
              continue;
            }
            final enabled = value['enabled'];
            final open = value['open'];
            final close = value['close'];
            if (enabled is! bool ||
                open is! String ||
                close is! String ||
                !timePattern.hasMatch(open) ||
                !timePattern.hasMatch(close)) {
              errors.add({
                'path': 'workingHours.$key',
                'message': 'Invalid working hours',
              });
              continue;
            }
            if (enabled && open.compareTo(close) >= 0) {
              errors.add({
                'path': 'workingHours.$key',
                'message': 'open must be before close',
              });
              continue;
            }
            normalized[key] = {
              'enabled': enabled,
              'open': open,
              'close': close,
            };
          }
          workingHoursUpdate = normalized;
        }
      }

      int? defaultSlotDurationUpdate;
      if (body.containsKey('defaultSlotDuration')) {
        final value = body['defaultSlotDuration'];
        if (value is! int || value < 10 || value > 240) {
          errors.add({
            'path': 'defaultSlotDuration',
            'message': 'Duration must be between 10 and 240 minutes',
          });
        } else {
          defaultSlotDurationUpdate = value;
        }
      }

      int? advanceBookingDaysUpdate;
      if (body.containsKey('advanceBookingDays')) {
        final value = body['advanceBookingDays'];
        if (value is! int || value < 1 || value > 365) {
          errors.add({
            'path': 'advanceBookingDays',
            'message': 'Advance booking days must be between 1 and 365',
          });
        } else {
          advanceBookingDaysUpdate = value;
        }
      }

      int? cancellationCutoffHoursUpdate;
      if (body.containsKey('cancellationCutoffHours')) {
        final value = body['cancellationCutoffHours'];
        if (value is! int || value < 0 || value > 168) {
          errors.add({
            'path': 'cancellationCutoffHours',
            'message': 'Cutoff hours must be between 0 and 168',
          });
        } else {
          cancellationCutoffHoursUpdate = value;
        }
      }

      String? cancellationPolicyNoteUpdate;
      if (body.containsKey('cancellationPolicyNote')) {
        final value = body['cancellationPolicyNote'];
        if (value != null && (value is! String || value.trim().length > 300)) {
          errors.add({
            'path': 'cancellationPolicyNote',
            'message': 'Policy note must be at most 300 characters',
          });
        } else {
          final trimmed = (value as String?)?.trim() ?? '';
          cancellationPolicyNoteUpdate = trimmed.isEmpty ? null : trimmed;
        }
      }

      bool? notifyOnNewBookingUpdate;
      if (body.containsKey('notifyOnNewBooking')) {
        final value = body['notifyOnNewBooking'];
        if (value is! bool) {
          errors.add({
            'path': 'notifyOnNewBooking',
            'message': 'Expected boolean',
          });
        } else {
          notifyOnNewBookingUpdate = value;
        }
      }

      bool? notifyOnCancellationUpdate;
      if (body.containsKey('notifyOnCancellation')) {
        final value = body['notifyOnCancellation'];
        if (value is! bool) {
          errors.add({
            'path': 'notifyOnCancellation',
            'message': 'Expected boolean',
          });
        } else {
          notifyOnCancellationUpdate = value;
        }
      }

      if (errors.isNotEmpty) return _validationError(errors);
      if (body.containsKey('name')) organization['name'] = name;
      if (body.containsKey('category')) organization['category'] = category;
      if (body.containsKey('description')) {
        organization['description'] = description.isEmpty ? null : description;
      }
      if (body.containsKey('city')) organization['city'] = city;
      if (body.containsKey('address')) organization['address'] = address;
      if (body.containsKey('phone')) {
        organization['phone'] = phone.isEmpty ? null : phone;
      }
      if (body.containsKey('workingHours')) {
        organization['workingHours'] = workingHoursUpdate;
      }
      if (defaultSlotDurationUpdate != null) {
        organization['defaultSlotDuration'] = defaultSlotDurationUpdate;
      }
      if (advanceBookingDaysUpdate != null) {
        organization['advanceBookingDays'] = advanceBookingDaysUpdate;
      }
      if (cancellationCutoffHoursUpdate != null) {
        organization['cancellationCutoffHours'] = cancellationCutoffHoursUpdate;
      }
      if (body.containsKey('cancellationPolicyNote')) {
        organization['cancellationPolicyNote'] = cancellationPolicyNoteUpdate;
      }
      if (notifyOnNewBookingUpdate != null) {
        organization['notifyOnNewBooking'] = notifyOnNewBookingUpdate;
      }
      if (notifyOnCancellationUpdate != null) {
        organization['notifyOnCancellation'] = notifyOnCancellationUpdate;
      }
      organization['updatedAt'] = DateTime.now().toUtc().toIso8601String();
      return _json(200, {'organization': _myOrganizationJson(organization)});
    }

    if (path == '/api/organizations' && method == 'POST') {
      final errors = <Map<String, String>>[];
      final name = (body['name'] as String? ?? '').trim();
      final category = body['category'] as String? ?? '';
      final description = (body['description'] as String? ?? '').trim();
      final city = (body['city'] as String? ?? '').trim();
      final address = (body['address'] as String? ?? '').trim();
      final phone = (body['phone'] as String? ?? '').trim();
      if (name.length < 2) {
        errors.add({
          'path': 'name',
          'message': 'Too small: expected string to have >=2 characters',
        });
      }
      if (!organizationCategories.contains(category)) {
        errors.add({
          'path': 'category',
          'message':
              'Invalid option: expected one of ${organizationCategories.map((c) => '"$c"').join('|')}',
        });
      }
      if (city.isEmpty) {
        errors.add({
          'path': 'city',
          'message': 'Too small: expected string to have >=1 characters',
        });
      }
      if (address.isEmpty) {
        errors.add({
          'path': 'address',
          'message': 'Too small: expected string to have >=1 characters',
        });
      }
      if (errors.isNotEmpty) return _validationError(errors);
      if (organizations.any((org) => org['ownerId'] == user['id'])) {
        return _error(409, 'You already own an organization');
      }
      final now = DateTime.now().toUtc().toIso8601String();
      final organization = {
        'id': _nextOrganizationId++,
        'name': name,
        'category': category,
        'description': description.isEmpty ? null : description,
        'city': city,
        'address': address,
        'phone': phone.isEmpty ? null : phone,
        'ownerId': user['id'],
        'workingHours': null,
        'defaultSlotDuration': 30,
        'advanceBookingDays': 30,
        'cancellationCutoffHours': 0,
        'cancellationPolicyNote': null,
        'notifyOnNewBooking': true,
        'notifyOnCancellation': true,
        'businessCode': _generateBusinessCode(name),
        'createdAt': now,
        'updatedAt': now,
      };
      organizations.add(organization);
      user['role'] = 'ADMIN';
      final token = 'token-${_tokenCounter++}';
      tokens[token] = user['id'] as int;
      return _json(201, {
        'message': 'Organization created successfully',
        'organization': _myOrganizationJson(organization),
        'user': _publicUser(user),
        'token': token,
      });
    }

    if (path.startsWith('/api/organizations/code/') && method == 'GET') {
      final code = path.split('/').last.trim().toUpperCase();
      final organization = organizations
          .where(
            (org) => (org['businessCode'] as String?)?.toUpperCase() == code,
          )
          .firstOrNull;
      if (organization == null) {
        return _error(404, 'No business found with that code');
      }
      return _json(200, {'organization': _organizationJson(organization)});
    }

    if (path.startsWith('/api/organizations/') && method == 'GET') {
      final id = int.tryParse(path.split('/').last);
      if (id == null || id <= 0) {
        return _error(400, 'Invalid organization id');
      }
      final organization = organizations
          .where((org) => org['id'] == id)
          .firstOrNull;
      if (organization == null) {
        return _error(404, 'Organization not found');
      }
      return _json(200, {'organization': _organizationJson(organization)});
    }

    if (path == '/api/recommendations/slots' && method == 'GET') {
      final limit = int.tryParse(query['limit'] ?? '5') ?? 5;
      final organizationIdRaw = query['organizationId'];
      int? organizationFilter;
      if (organizationIdRaw != null) {
        organizationFilter = int.tryParse(organizationIdRaw);
        if (organizationFilter == null || organizationFilter <= 0) {
          return _error(400, 'organizationId must be a positive integer');
        }
      }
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
            if (organizationFilter != null &&
                slot['organizationId'] != organizationFilter) {
              return false;
            }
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
      int? organizationFilter;
      if (query['mine'] == 'true') {
        if (!isAdmin) return _error(403, 'Admin access required');
        final organization = organizations
            .where((org) => org['ownerId'] == user['id'])
            .firstOrNull;
        if (organization == null) {
          return _error(403, 'Please create your organization profile first');
        }
        organizationFilter = organization['id'] as int;
      } else if (query['organizationId'] != null) {
        organizationFilter = int.tryParse(query['organizationId']!);
        if (organizationFilter == null || organizationFilter <= 0) {
          return _error(400, 'organizationId must be a positive integer');
        }
      }
      var result = slots.where((slot) {
        final wantedStatus = status ?? 'AVAILABLE';
        if (wantedStatus != 'ALL' && slot['status'] != wantedStatus) {
          return false;
        }
        if (date != null && slot['date'] != date) return false;
        if (organizationFilter != null &&
            slot['organizationId'] != organizationFilter) {
          return false;
        }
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
      final organization = organizations
          .where((org) => org['ownerId'] == user['id'])
          .firstOrNull;
      if (organization == null) {
        return _error(403, 'Please create your organization profile first');
      }
      final date = body['date'] as String? ?? '';
      final startTime = body['startTime'] as String? ?? '';
      final endTime = body['endTime'] as String? ?? '';
      final mode = body['mode'] as String? ?? 'IN_PERSON';
      final rawServiceName = body['serviceName'];
      final rawPrice = body['price'];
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
      if (!const ['IN_PERSON', 'ONLINE'].contains(mode)) {
        errors.add({
          'path': 'mode',
          'message': 'Invalid option: expected one of "IN_PERSON"|"ONLINE"',
        });
      }
      if (rawServiceName != null &&
          (rawServiceName is! String || rawServiceName.trim().length > 80)) {
        errors.add({
          'path': 'serviceName',
          'message': 'Service name must be 80 characters or fewer',
        });
      }
      if (rawPrice != null &&
          (rawPrice is! int || rawPrice < 0 || rawPrice > 1000000)) {
        errors.add({
          'path': 'price',
          'message': 'Price must be between 0 and 1000000',
        });
      }
      if (errors.isNotEmpty) return _validationError(errors);
      if (endTime.compareTo(startTime) <= 0) {
        return _error(400, 'endTime must be after startTime');
      }
      final serviceName =
          rawServiceName is String && rawServiceName.trim().isNotEmpty
          ? rawServiceName.trim()
          : null;
      final slot = {
        'id': _nextSlotId++,
        'organizationId': organization['id'],
        'date': date,
        'startTime': startTime,
        'endTime': endTime,
        'mode': mode,
        'status': 'AVAILABLE',
        'serviceName': serviceName,
        'price': rawPrice,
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
      final mode =
          body['mode'] as String? ?? slot['mode'] as String? ?? 'IN_PERSON';
      final rawServiceName = body['serviceName'];
      final rawPrice = body['price'];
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
      if (!const ['IN_PERSON', 'ONLINE'].contains(mode)) {
        errors.add({
          'path': 'mode',
          'message': 'Invalid option: expected one of "IN_PERSON"|"ONLINE"',
        });
      }
      if (body.containsKey('serviceName') &&
          rawServiceName != null &&
          (rawServiceName is! String || rawServiceName.trim().length > 80)) {
        errors.add({
          'path': 'serviceName',
          'message': 'Service name must be 80 characters or fewer',
        });
      }
      if (body.containsKey('price') &&
          rawPrice != null &&
          (rawPrice is! int || rawPrice < 0 || rawPrice > 1000000)) {
        errors.add({
          'path': 'price',
          'message': 'Price must be between 0 and 1000000',
        });
      }
      if (errors.isNotEmpty) return _validationError(errors);
      if (endTime.compareTo(startTime) <= 0) {
        return _error(400, 'endTime must be after startTime');
      }
      slot['date'] = date;
      slot['startTime'] = startTime;
      slot['endTime'] = endTime;
      slot['mode'] = mode;
      if (body.containsKey('serviceName')) {
        slot['serviceName'] =
            rawServiceName is String && rawServiceName.trim().isNotEmpty
            ? rawServiceName.trim()
            : null;
      }
      if (body.containsKey('price')) slot['price'] = rawPrice;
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
      final id = _nextBookingId++;
      final booking = {
        'id': id,
        'userId': user['id'],
        'slotId': slotId,
        'status': 'CONFIRMED',
        'qrToken': 'qr-$id',
        'createdAt': DateTime.now().toUtc().toIso8601String(),
      };
      bookings.add(booking);
      if (slot['mode'] == 'ONLINE') _meetingUrlFor(id);
      return _json(201, _bookingJson(booking));
    }

    if (path.startsWith('/api/bookings/') &&
        path.endsWith('/meeting') &&
        method == 'GET') {
      final segments = path.split('/');
      final id = int.tryParse(segments[segments.length - 2]);
      if (id == null || id <= 0) return _error(400, 'Invalid booking id');
      final booking = bookings.where((b) => b['id'] == id).firstOrNull;
      if (booking == null) return _error(404, 'Booking not found');
      final slot = slots.where((s) => s['id'] == booking['slotId']).firstOrNull;
      if (slot == null) return _error(404, 'Slot not found');
      if (!_canAccessMeeting(booking, slot, user)) {
        return _error(403, 'You do not have access to this meeting');
      }
      if (slot['mode'] != 'ONLINE') {
        return _error(400, 'This booking is not an online session');
      }
      if (!const ['CONFIRMED', 'CHECKED_IN'].contains(booking['status'])) {
        return _error(400, 'This booking is no longer active');
      }
      return _meetingResponse(booking, slot);
    }

    if (path.startsWith('/api/bookings/') &&
        path.endsWith('/join') &&
        method == 'POST') {
      final segments = path.split('/');
      final id = int.tryParse(segments[segments.length - 2]);
      if (id == null || id <= 0) return _error(400, 'Invalid booking id');
      final booking = bookings.where((b) => b['id'] == id).firstOrNull;
      if (booking == null) return _error(404, 'Booking not found');
      final slot = slots.where((s) => s['id'] == booking['slotId']).firstOrNull;
      if (slot == null) return _error(404, 'Slot not found');
      if (!_canAccessMeeting(booking, slot, user)) {
        return _error(403, 'You do not have access to this meeting');
      }
      if (slot['mode'] != 'ONLINE') {
        return _error(400, 'This booking is not an online session');
      }
      if (!const ['CONFIRMED', 'CHECKED_IN'].contains(booking['status'])) {
        return _error(400, 'This booking is no longer active');
      }
      final now = DateTime.now().toUtc();
      final window = meetingWindows[id] ?? _defaultMeetingWindow(slot);
      if (now.isBefore(window.unlockAt) || now.isAfter(window.expiresAt)) {
        return _error(403, 'Meeting link is not available right now');
      }
      var bookingStatus = booking['status'] as String;
      if (booking['userId'] == user['id'] && booking['status'] == 'CONFIRMED') {
        booking['status'] = 'CHECKED_IN';
        booking['checkedInAt'] = now.toIso8601String();
        bookingStatus = 'CHECKED_IN';
      }
      return _json(200, {
        'unlocked': true,
        'meetingUrl': _meetingUrlFor(id),
        'bookingStatus': bookingStatus,
      });
    }

    if (path.startsWith('/api/bookings/') &&
        path.endsWith('/qr') &&
        method == 'GET') {
      final segments = path.split('/');
      final id = int.tryParse(segments[segments.length - 2]);
      if (id == null || id <= 0) return _error(400, 'Invalid booking id');
      final booking = bookings.where((b) => b['id'] == id).firstOrNull;
      if (booking == null) return _error(404, 'Booking not found');
      if (booking['userId'] != user['id'] && !isAdmin) {
        return _error(403, 'You can only view your own bookings');
      }
      if (booking['qrToken'] == null && booking['status'] == 'CONFIRMED') {
        booking['qrToken'] = 'qr-$id';
      }
      final slot = slots.where((s) => s['id'] == booking['slotId']).firstOrNull;
      final owner = users
          .where((u) => u['id'] == booking['userId'])
          .firstOrNull;
      return _json(200, {
        'bookingId': booking['id'],
        'qrToken': booking['qrToken'],
        'status': booking['status'],
        'checkedInAt': booking['checkedInAt'],
        'slot': slot == null ? null : _slotJson(slot),
        'user': owner == null ? null : _publicUser(owner),
      });
    }

    if (path == '/api/admin/check-in' && method == 'POST') {
      if (!isAdmin) return _error(403, 'Admin access required');
      final qrToken = body['qrToken'];
      if (qrToken is! String || qrToken.isEmpty) {
        return _validationError([
          {
            'path': 'qrToken',
            'message': 'Too small: expected string to have >=1 characters',
          },
        ]);
      }
      final booking = bookings
          .where((b) => b['qrToken'] == qrToken)
          .firstOrNull;
      if (booking == null) return _error(404, 'Invalid QR code');
      if (booking['status'] == 'CHECKED_IN') {
        return _error(409, 'Customer is already checked in');
      }
      if (booking['status'] == 'CANCELLED') {
        return _error(400, 'Booking has been cancelled');
      }
      if (booking['status'] == 'NO_SHOW') {
        return _error(400, 'Booking was marked as no-show');
      }
      if (booking['status'] == 'COMPLETED') {
        return _error(400, 'Booking is already completed');
      }
      booking['status'] = 'CHECKED_IN';
      booking['checkedInAt'] = DateTime.now().toUtc().toIso8601String();
      return _json(200, {
        'message': 'Check-in successful',
        'booking': _bookingJson(booking, includeUser: true),
      });
    }

    if (path == '/api/admin/check-ins' && method == 'GET') {
      if (!isAdmin) return _error(403, 'Admin access required');
      final result = bookings.where((b) => b['status'] == 'CHECKED_IN').toList()
        ..sort(
          (a, b) => ((b['checkedInAt'] as String?) ?? '').compareTo(
            (a['checkedInAt'] as String?) ?? '',
          ),
        );
      return _json(
        200,
        result.map((b) => _bookingJson(b, includeUser: true)).toList(),
      );
    }

    if (path.startsWith('/api/bookings/') &&
        path.endsWith('/reschedule') &&
        method == 'PATCH') {
      final segments = path.split('/');
      final id = int.tryParse(segments[segments.length - 2]);
      if (id == null || id <= 0) return _error(400, 'Invalid booking id');
      final booking = bookings.where((b) => b['id'] == id).firstOrNull;
      if (booking == null) return _error(404, 'Booking not found');
      if (booking['userId'] != user['id']) {
        return _error(403, 'You can only reschedule your own bookings');
      }
      if (booking['status'] != 'CONFIRMED') {
        return _error(400, 'Only confirmed bookings can be rescheduled');
      }
      final count = (booking['rescheduledCount'] as int?) ?? 0;
      if (count >= 2) {
        return _error(
          400,
          'This booking has reached the maximum of 2 reschedules',
        );
      }
      final newSlotId = body['newSlotId'];
      if (newSlotId is! int || newSlotId <= 0) {
        return _error(400, 'newSlotId must be a positive integer');
      }
      if (newSlotId == booking['slotId']) {
        return _error(400, 'Please select a different time slot');
      }
      final newSlot = slots.where((s) => s['id'] == newSlotId).firstOrNull;
      if (newSlot == null) return _error(404, 'Slot not found');
      final oldSlot = slots
          .where((s) => s['id'] == booking['slotId'])
          .firstOrNull;
      if (oldSlot == null) return _error(404, 'Slot not found');
      if (newSlot['organizationId'] != oldSlot['organizationId']) {
        return _error(
          400,
          'You can only reschedule to another slot in the same organization',
        );
      }
      if (newSlot['status'] != 'AVAILABLE') {
        return _error(409, 'Selected slot is no longer available');
      }
      oldSlot['status'] = 'AVAILABLE';
      newSlot['status'] = 'BOOKED';
      booking['slotId'] = newSlotId;
      booking['rescheduledCount'] = count + 1;
      return _json(200, {
        'message': 'Appointment rescheduled successfully',
        'booking': _bookingJson(booking),
      });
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

    if (path.startsWith('/api/admin/bookings/') &&
        path.endsWith('/status') &&
        method == 'PATCH') {
      if (!isAdmin) return _error(403, 'Admin access required');
      final segments = path.split('/');
      final id = int.tryParse(segments[segments.length - 2]);
      if (id == null || id <= 0) return _error(400, 'Invalid booking id');
      final status = body['status'];
      if (status is! String ||
          !const ['COMPLETED', 'NO_SHOW', 'CANCELLED'].contains(status)) {
        return _validationError([
          {
            'path': 'status',
            'message': 'Invalid option: expected one of "COMPLETED"|"NO_SHOW"|"CANCELLED"',
          },
        ]);
      }
      final booking = bookings.where((b) => b['id'] == id).firstOrNull;
      if (booking == null) return _error(404, 'Booking not found');
      if (const [
        'CANCELLED',
        'COMPLETED',
        'NO_SHOW',
      ].contains(booking['status'])) {
        return _error(400, 'Booking status cannot be changed once finalized');
      }
      if (booking['status'] == 'CHECKED_IN' && status != 'COMPLETED') {
        return _error(400, 'Checked-in bookings can only be completed');
      }
      booking['status'] = status;
      if (status == 'COMPLETED') {
        booking['completedAt'] = DateTime.now().toUtc().toIso8601String();
      }
      if (status == 'NO_SHOW') {
        booking['noShowAt'] = DateTime.now().toUtc().toIso8601String();
      }
      if (status == 'CANCELLED') {
        final slot = slots
            .where((s) => s['id'] == booking['slotId'])
            .firstOrNull;
        slot?['status'] = 'AVAILABLE';
      }
      return _json(200, {
        'message': 'Booking status updated',
        'booking': _bookingJson(booking, includeUser: true),
      });
    }

    if (path == '/api/admin/analytics' && method == 'GET') {
      if (!isAdmin) return _error(403, 'Admin access required');
      final counts = {
        'CONFIRMED': 0,
        'CHECKED_IN': 0,
        'COMPLETED': 0,
        'CANCELLED': 0,
        'NO_SHOW': 0,
      };
      var totalAppointments = 0;
      final timeCounts = <String, int>{};
      final noShowCounts = <int, int>{};
      final now = DateTime.now().toUtc();
      final days = [
        for (var i = 6; i >= 0; i--)
          DateTime.utc(now.year, now.month, now.day - i),
      ];
      String isoDate(DateTime value) {
        final y = value.year.toString().padLeft(4, '0');
        final m = value.month.toString().padLeft(2, '0');
        final d = value.day.toString().padLeft(2, '0');
        return '$y-$m-$d';
      }

      final dailyCounts = {for (final day in days) isoDate(day): 0};
      for (final booking in bookings) {
        final status = booking['status'] as String? ?? 'CONFIRMED';
        counts[status] = (counts[status] ?? 0) + 1;
        totalAppointments += 1;
        if (status == 'NO_SHOW') {
          final userId = booking['userId'] as int;
          noShowCounts[userId] = (noShowCounts[userId] ?? 0) + 1;
        }
        final slot = slots
            .where((s) => s['id'] == booking['slotId'])
            .firstOrNull;
        if (slot == null) continue;
        final day = slot['date'] as String;
        if (dailyCounts.containsKey(day)) {
          dailyCounts[day] = dailyCounts[day]! + 1;
        }
        final startTime = slot['startTime'] as String;
        timeCounts[startTime] = (timeCounts[startTime] ?? 0) + 1;
      }
      final popularTimes = timeCounts.entries.toList()
        ..sort((a, b) {
          final byCount = b.value.compareTo(a.value);
          return byCount != 0 ? byCount : a.key.compareTo(b.key);
        });
      final flaggedCustomersCount = noShowCounts.values
          .where((count) => count >= noShowFlagThreshold)
          .length;
      return _json(200, {
        'summary': {
          'totalAppointments': totalAppointments,
          'confirmed': counts['CONFIRMED'],
          'checkedIn': counts['CHECKED_IN'],
          'completed': counts['COMPLETED'],
          'cancelled': counts['CANCELLED'],
          'noShows': counts['NO_SHOW'],
          'attendanceRate': _percent(
            (counts['COMPLETED'] ?? 0) + (counts['CHECKED_IN'] ?? 0),
            totalAppointments,
          ),
          'noShowRate': _percent(counts['NO_SHOW'] ?? 0, totalAppointments),
        },
        'dailyTrends': [
          for (final day in days)
            {'date': isoDate(day), 'count': dailyCounts[isoDate(day)]},
        ],
        'popularTimes': [
          for (final entry in popularTimes.take(5))
            {'startTime': entry.key, 'count': entry.value},
        ],
        'flaggedCustomersCount': flaggedCustomersCount,
      });
    }

    if (path == '/api/admin/no-shows' && method == 'GET') {
      if (!isAdmin) return _error(403, 'Admin access required');
      final statsByUser = <int, Map<String, int>>{};
      for (final booking in bookings) {
        final userId = booking['userId'] as int;
        final stats = statsByUser.putIfAbsent(
          userId,
          () => {
            'totalBookings': 0,
            'confirmed': 0,
            'checkedIn': 0,
            'completed': 0,
            'cancelled': 0,
            'noShows': 0,
          },
        );
        stats['totalBookings'] = stats['totalBookings']! + 1;
        final key = _statusStatKeys[booking['status']];
        if (key != null) stats[key] = stats[key]! + 1;
      }
      final customerSummary = <Map<String, dynamic>>[];
      for (final entry in statsByUser.entries) {
        final noShows = entry.value['noShows'] ?? 0;
        if (noShows < 1) continue;
        final customer = users.where((u) => u['id'] == entry.key).firstOrNull;
        customerSummary.add({
          'userId': entry.key,
          'name': customer?['name'],
          'email': customer?['email'],
          'totalBookings': entry.value['totalBookings'],
          'completed': entry.value['completed'],
          'cancelled': entry.value['cancelled'],
          'noShows': noShows,
          'flagStatus': _attendanceFlag(noShows),
        });
      }
      customerSummary.sort(
        (a, b) => (b['noShows'] as int).compareTo(a['noShows'] as int),
      );
      final records = bookings.where((b) => b['status'] == 'NO_SHOW').toList()
        ..sort(
          (a, b) => ((b['noShowAt'] as String?) ?? '').compareTo(
            (a['noShowAt'] as String?) ?? '',
          ),
        );
      return _json(200, {
        'thresholds': {
          'warning': noShowWarningThreshold,
          'flag': noShowFlagThreshold,
        },
        'records': records
            .map((b) => _bookingJson(b, includeUser: true))
            .toList(),
        'customerSummary': customerSummary,
      });
    }

    if (path.startsWith('/api/admin/customers/') &&
        path.endsWith('/history') &&
        method == 'GET') {
      if (!isAdmin) return _error(403, 'Admin access required');
      final segments = path.split('/');
      final id = int.tryParse(segments[segments.length - 2]);
      if (id == null || id <= 0) return _error(400, 'Invalid customer id');
      final customer = users.where((u) => u['id'] == id).firstOrNull;
      if (customer == null) return _error(404, 'Customer not found');
      final userBookings = bookings.where((b) => b['userId'] == id).toList()
        ..sort(
          (a, b) => ((b['createdAt'] as String?) ?? '').compareTo(
            (a['createdAt'] as String?) ?? '',
          ),
        );
      final stats = {
        'totalBookings': userBookings.length,
        'confirmed': 0,
        'checkedIn': 0,
        'completed': 0,
        'cancelled': 0,
        'noShows': 0,
      };
      for (final booking in userBookings) {
        final key = _statusStatKeys[booking['status']];
        if (key != null) stats[key] = stats[key]! + 1;
      }
      return _json(200, {
        'customer': {
          'id': customer['id'],
          'name': customer['name'],
          'email': customer['email'],
        },
        'stats': {...stats, 'flagStatus': _attendanceFlag(stats['noShows']!)},
        'bookings': userBookings.map((b) => _bookingJson(b)).toList(),
      });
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
