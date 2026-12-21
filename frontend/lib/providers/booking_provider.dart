import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../models/analytics_model.dart';
import '../models/booking_model.dart';
import '../models/meeting_access_model.dart';
import '../services/api_client.dart';
import '../services/notification_service.dart';
import 'notification_provider.dart';
import 'slot_provider.dart';

/// Holds bookings and keeps [SlotProvider] in sync after changes.
class BookingProvider extends ChangeNotifier {
  BookingProvider(
    this._api,
    this._slots, {
    NotificationService? notificationService,
    this.notificationProvider,
  }) : _notificationService =
           notificationService ?? NotificationService(enabled: false);

  final ApiClient _api;
  final SlotProvider _slots;
  final NotificationService _notificationService;
  final NotificationProvider? notificationProvider;
  final List<Booking> _bookings = [];
  bool _isLoading = false;

  List<Booking> get bookings => List.unmodifiable(_bookings);
  bool get isLoading => _isLoading;

  /// GET `/api/bookings` (admin: every user's bookings)
  Future<List<Booking>> fetchAllBookings() async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _api.dio.get('/api/bookings');
      final bookings = _parseBookings(response.data);
      _bookings
        ..clear()
        ..addAll(bookings);
      return bookings;
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// GET `/api/bookings/my?filter=upcoming|history`
  Future<List<Booking>> fetchMyBookings({String? filter}) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _api.dio.get(
        '/api/bookings/my',
        queryParameters: {'filter': ?filter},
      );
      final bookings = _parseBookings(response.data);
      _bookings
        ..clear()
        ..addAll(bookings);
      return bookings;
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// POST `/api/bookings` with `{ slotId }`
  Future<Booking> createBooking({required int slotId}) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _api.dio.post(
        '/api/bookings',
        data: {'slotId': slotId},
      );
      final booking = _parseBooking(response.data);
      _bookings.removeWhere((item) => item.id == booking.id);
      _bookings.insert(0, booking);
      await _notifyBookingCreated(booking);
      await _refreshSlots();
      return booking;
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// PATCH `/api/bookings/:id/cancel`
  Future<Booking> cancelBooking(int bookingId) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _api.dio.patch('/api/bookings/$bookingId/cancel');
      final booking = _parseBooking(response.data);
      final index = _bookings.indexWhere((item) => item.id == booking.id);
      if (index == -1) {
        _bookings.insert(0, booking);
      } else {
        _bookings[index] = booking;
      }
      try {
        await _notificationService.cancelBookingReminder(bookingId);
        if (notificationProvider?.localRemindersEnabled ?? true) {
          await _notificationService.showBookingCancelled(bookingId);
        }
      } catch (_) {
        // Cancelling the reminder must never block the cancellation.
      }
      await _refreshSlots();
      return booking;
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// PATCH `/api/bookings/:id/reschedule` with `{ newSlotId }`
  Future<Booking> rescheduleBooking({
    required int bookingId,
    required int newSlotId,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _api.dio.patch(
        '/api/bookings/$bookingId/reschedule',
        data: {'newSlotId': newSlotId},
      );
      final data = Map<String, dynamic>.from(response.data as Map);
      final booking = _parseBooking(data['booking'] ?? data);
      final index = _bookings.indexWhere((item) => item.id == booking.id);
      if (index == -1) {
        _bookings.insert(0, booking);
      } else {
        _bookings[index] = booking;
      }
      try {
        await _notificationService.cancelBookingReminder(bookingId);
        if (notificationProvider?.localRemindersEnabled ?? true) {
          await _notificationService.scheduleBookingReminder(
            booking,
            minutesBefore: notificationProvider?.reminderMinutesBefore ?? 15,
          );
        }
      } catch (_) {
        // Reminders are best-effort; the reschedule already succeeded.
      }
      await _refreshSlots();
      return booking;
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// GET `/api/bookings/:id/qr`
  Future<String?> fetchBookingQr(int bookingId) async {
    try {
      final response = await _api.dio.get('/api/bookings/$bookingId/qr');
      final data = Map<String, dynamic>.from(response.data as Map);
      return data['qrToken'] as String?;
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    }
  }

  /// GET `/api/bookings/:id/meeting`
  Future<MeetingAccessModel> fetchMeetingAccess(int bookingId) async {
    try {
      final response = await _api.dio.get('/api/bookings/$bookingId/meeting');
      return MeetingAccessModel.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    }
  }

  /// POST `/api/bookings/:id/join`
  Future<String?> joinMeeting(int bookingId) async {
    try {
      final response = await _api.dio.post('/api/bookings/$bookingId/join');
      final data = Map<String, dynamic>.from(response.data as Map);
      final status = data['bookingStatus'] as String?;
      if (status != null) {
        final index = _bookings.indexWhere((item) => item.id == bookingId);
        if (index != -1) {
          _bookings[index] = _bookings[index].copyWith(
            status: BookingStatus.fromApi(status),
          );
        }
        notifyListeners();
      }
      return data['meetingUrl'] as String?;
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    }
  }

  /// POST `/api/admin/check-in` with `{ qrToken }`
  Future<Booking> checkInByQr(String qrToken) async {
    try {
      final response = await _api.dio.post(
        '/api/admin/check-in',
        data: {'qrToken': qrToken},
      );
      final data = Map<String, dynamic>.from(response.data as Map);
      final booking = _parseBooking(data['booking']);
      final index = _bookings.indexWhere((item) => item.id == booking.id);
      if (index == -1) {
        _bookings.insert(0, booking);
      } else {
        _bookings[index] = booking;
      }
      notifyListeners();
      return booking;
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    }
  }

  /// GET `/api/admin/check-ins`
  Future<List<Booking>> fetchCheckIns() async {
    try {
      final response = await _api.dio.get('/api/admin/check-ins');
      return _parseBookings(response.data);
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    }
  }

  /// PATCH `/api/admin/bookings/:id/status` with `{ status }`
  Future<Booking> updateBookingStatus(int bookingId, String status) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _api.dio.patch(
        '/api/admin/bookings/$bookingId/status',
        data: {'status': status},
      );
      final data = Map<String, dynamic>.from(response.data as Map);
      final booking = _parseBooking(data['booking']);
      final index = _bookings.indexWhere((item) => item.id == booking.id);
      if (index == -1) {
        _bookings.insert(0, booking);
      } else {
        _bookings[index] = booking;
      }
      if (status == BookingStatus.cancelled.apiValue) {
        await _refreshSlots();
      }
      return booking;
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// GET `/api/admin/analytics`
  Future<AdminAnalytics> fetchAdminAnalytics() async {
    try {
      final response = await _api.dio.get('/api/admin/analytics');
      return AdminAnalytics.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    }
  }

  /// GET `/api/admin/no-shows`
  Future<NoShowReport> fetchNoShows() async {
    try {
      final response = await _api.dio.get('/api/admin/no-shows');
      return NoShowReport.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    }
  }

  /// GET `/api/admin/customers/:id/history`
  Future<CustomerHistory> fetchCustomerHistory(int userId) async {
    try {
      final response = await _api.dio.get(
        '/api/admin/customers/$userId/history',
      );
      return CustomerHistory.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    }
  }

  Future<void> _refreshSlots() async {
    try {
      await _slots.fetchSlots();
    } catch (_) {
      // The booking change already succeeded; slots refresh on the next load.
    }
    try {
      await _slots.fetchRecommendations();
    } catch (_) {
      // Recommendations stay stale until the next successful load.
    }
  }

  Future<void> _notifyBookingCreated(Booking booking) async {
    final preferences = notificationProvider;
    if (preferences != null && !preferences.localRemindersEnabled) return;
    try {
      await _notificationService.showBookingConfirmed(booking);
      await _notificationService.scheduleBookingReminder(
        booking,
        minutesBefore: preferences?.reminderMinutesBefore ?? 15,
      );
    } catch (_) {
      // Reminders are best-effort; the booking itself already succeeded.
    }
  }

  static List<Booking> _parseBookings(Object? data) {
    return (data as List).map((item) => _parseBooking(item)).toList();
  }

  static Booking _parseBooking(Object? data) {
    return Booking.fromJson(Map<String, dynamic>.from(data as Map));
  }
}
