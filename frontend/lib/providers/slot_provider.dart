import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../models/slot_model.dart';
import '../services/api_client.dart';

/// Holds appointment slots from the API.
class SlotProvider extends ChangeNotifier {
  SlotProvider(this._api);

  final ApiClient _api;
  final List<Slot> _slots = [];
  final List<RecommendedSlot> _recommendations = [];
  bool _isLoading = false;
  bool _isLoadingRecommendations = false;
  String? _preferredTimeBucket;

  List<Slot> get slots => List.unmodifiable(_slots);
  bool get isLoading => _isLoading;
  List<RecommendedSlot> get recommendations =>
      List.unmodifiable(_recommendations);
  bool get isLoadingRecommendations => _isLoadingRecommendations;
  String? get preferredTimeBucket => _preferredTimeBucket;

  Slot? findById(int id) {
    for (final slot in _slots) {
      if (slot.id == id) return slot;
    }
    return null;
  }

  /// GET `/api/slots?date=...&status=...&organizationId=...&mine=true`
  ///
  /// A null [status] asks for every slot (`status=ALL`), which is what the
  /// admin screen needs. Pass [SlotStatus.available] for the user list.
  Future<List<Slot>> fetchSlots({
    String? date,
    SlotStatus? status,
    int? organizationId,
    bool mine = false,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _api.dio.get(
        '/api/slots',
        queryParameters: {
          'status': status?.apiValue ?? 'ALL',
          if (date != null && date.isNotEmpty) 'date': date,
          'organizationId': ?organizationId,
          if (mine) 'mine': 'true',
        },
      );
      final slots = _parseSlots(response.data);
      _slots
        ..clear()
        ..addAll(slots);
      return slots;
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// GET `/api/recommendations/slots?limit=...&organizationId=...`
  Future<List<RecommendedSlot>> fetchRecommendations({
    int limit = 5,
    int? organizationId,
  }) async {
    _isLoadingRecommendations = true;
    notifyListeners();
    try {
      final response = await _api.dio.get(
        '/api/recommendations/slots',
        queryParameters: {'limit': limit, 'organizationId': ?organizationId},
      );
      final data = Map<String, dynamic>.from(response.data as Map);
      final recommendations = (data['recommendations'] as List? ?? const [])
          .map((item) {
            return RecommendedSlot.fromJson(
              Map<String, dynamic>.from(item as Map),
            );
          })
          .toList();
      _preferredTimeBucket = data['preferredTimeBucket'] as String?;
      _recommendations
        ..clear()
        ..addAll(recommendations);
      return recommendations;
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    } finally {
      _isLoadingRecommendations = false;
      notifyListeners();
    }
  }

  /// POST `/api/slots` (admin)
  Future<Slot> createSlot({
    required String date,
    required String startTime,
    required String endTime,
    String mode = 'IN_PERSON',
    String? serviceName,
    int? price,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _api.dio.post(
        '/api/slots',
        data: {
          'date': date,
          'startTime': startTime,
          'endTime': endTime,
          'mode': mode,
          if (serviceName != null && serviceName.trim().isNotEmpty)
            'serviceName': serviceName.trim(),
          'price': ?price,
        },
      );
      final slot = _parseSlot(response.data);
      _slots.add(slot);
      _slots.sort(_compareSlots);
      return slot;
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// PATCH `/api/slots/:id` (admin, unbooked slots only)
  Future<Slot> updateSlot(
    int id, {
    String? date,
    String? startTime,
    String? endTime,
    String? mode,
    String? serviceName,
    int? price,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _api.dio.patch(
        '/api/slots/$id',
        data: {
          'date': ?date,
          'startTime': ?startTime,
          'endTime': ?endTime,
          'mode': ?mode,
          if (serviceName != null)
            'serviceName': serviceName.trim().isEmpty
                ? null
                : serviceName.trim(),
          'price': ?price,
        },
      );
      final updated = _parseSlot(response.data);
      final index = _slots.indexWhere((slot) => slot.id == id);
      if (index == -1) {
        _slots.add(updated);
      } else {
        _slots[index] = updated;
      }
      _slots.sort(_compareSlots);
      return updated;
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// DELETE `/api/slots/:id` (admin, slots without bookings only)
  Future<void> deleteSlot(int id) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _api.dio.delete('/api/slots/$id');
      _slots.removeWhere((slot) => slot.id == id);
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  static List<Slot> _parseSlots(Object? data) {
    return (data as List).map((item) => _parseSlot(item)).toList();
  }

  static Slot _parseSlot(Object? data) {
    return Slot.fromJson(Map<String, dynamic>.from(data as Map));
  }

  static int _compareSlots(Slot a, Slot b) {
    final byDate = a.date.compareTo(b.date);
    return byDate != 0 ? byDate : a.startTime.compareTo(b.startTime);
  }
}
