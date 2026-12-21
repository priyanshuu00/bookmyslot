import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../models/organization_model.dart';
import '../models/user_model.dart';
import '../services/api_client.dart';
import 'auth_provider.dart';

/// Holds the multi-tenant organization directory and the admin's own business.
class OrganizationProvider extends ChangeNotifier {
  OrganizationProvider(this._api, this._auth);

  final ApiClient _api;
  final AuthProvider _auth;
  final List<OrganizationModel> _organizations = [];
  final List<BlockedDateModel> _blockedDates = [];
  OrganizationModel? _myOrganization;
  bool _isLoading = false;
  bool _isLoadingMyOrganization = false;

  List<OrganizationModel> get organizations =>
      List.unmodifiable(_organizations);
  OrganizationModel? get myOrganization => _myOrganization;
  List<BlockedDateModel> get blockedDates => List.unmodifiable(_blockedDates);
  bool get isLoading => _isLoading;
  bool get isLoadingMyOrganization => _isLoadingMyOrganization;

  /// GET `/api/organizations?q=...&category=...&city=...`
  Future<List<OrganizationModel>> fetchOrganizations({
    String? query,
    String? category,
    String? city,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _api.dio.get(
        '/api/organizations',
        queryParameters: {
          if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
          if (category != null && category.isNotEmpty) 'category': category,
          if (city != null && city.trim().isNotEmpty) 'city': city.trim(),
        },
      );
      final data = Map<String, dynamic>.from(response.data as Map);
      final organizations = (data['organizations'] as List? ?? const [])
          .map(
            (item) => OrganizationModel.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList();
      _organizations
        ..clear()
        ..addAll(organizations);
      return organizations;
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// GET `/api/organizations/code/:code`
  Future<OrganizationModel> findByBusinessCode(String code) async {
    try {
      final response = await _api.dio.get(
        '/api/organizations/code/${Uri.encodeComponent(code.trim())}',
      );
      final data = Map<String, dynamic>.from(response.data as Map);
      return OrganizationModel.fromJson(
        Map<String, dynamic>.from(data['organization'] as Map),
      );
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    }
  }

  /// GET `/api/organizations/:id`
  Future<OrganizationModel> fetchOrganization(int id) async {
    try {
      final response = await _api.dio.get('/api/organizations/$id');
      final data = Map<String, dynamic>.from(response.data as Map);
      final organization = OrganizationModel.fromJson(
        Map<String, dynamic>.from(data['organization'] as Map),
      );
      final index = _organizations.indexWhere(
        (item) => item.id == organization.id,
      );
      if (index != -1) _organizations[index] = organization;
      return organization;
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    }
  }

  /// GET `/api/organizations/me`. Returns null when the admin has no profile.
  Future<OrganizationModel?> fetchMyOrganization() async {
    _isLoadingMyOrganization = true;
    notifyListeners();
    try {
      final response = await _api.dio.get('/api/organizations/me');
      final data = Map<String, dynamic>.from(response.data as Map);
      final organization = OrganizationModel.fromJson(
        Map<String, dynamic>.from(data['organization'] as Map),
      );
      _myOrganization = organization;
      _syncBlockedDates(organization);
      return organization;
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) {
        _myOrganization = null;
        _blockedDates.clear();
        return null;
      }
      throw Exception(_api.errorMessage(error));
    } finally {
      _isLoadingMyOrganization = false;
      notifyListeners();
    }
  }

  /// POST `/api/organizations`
  ///
  /// The backend promotes the owner to ADMIN and returns a fresh JWT, which is
  /// applied to [AuthProvider] so the app switches to the admin home.
  Future<OrganizationModel> createOrganization({
    required String name,
    required String category,
    String? description,
    required String city,
    required String address,
    String? phone,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _api.dio.post(
        '/api/organizations',
        data: {
          'name': name.trim(),
          'category': category,
          if (description != null && description.trim().isNotEmpty)
            'description': description.trim(),
          'city': city.trim(),
          'address': address.trim(),
          if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
        },
      );
      final data = Map<String, dynamic>.from(response.data as Map);
      final organization = OrganizationModel.fromJson(
        Map<String, dynamic>.from(data['organization'] as Map),
      );
      final user = User.fromJson(
        Map<String, dynamic>.from(data['user'] as Map),
      );
      final token = data['token'] as String?;
      if (token == null || token.isEmpty) {
        throw Exception('The server did not return a new session token.');
      }
      await _auth.applySession(token: token, user: user);
      _myOrganization = organization;
      _organizations.removeWhere((item) => item.id == organization.id);
      _organizations.insert(0, organization);
      return organization;
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// PATCH `/api/organizations/me`
  Future<OrganizationModel> updateMyOrganization({
    String? name,
    String? category,
    String? description,
    String? city,
    String? address,
    String? phone,
    Map<String, WorkingDayHours>? workingHours,
    int? defaultSlotDuration,
    int? advanceBookingDays,
    int? cancellationCutoffHours,
    String? cancellationPolicyNote,
    bool? notifyOnNewBooking,
    bool? notifyOnCancellation,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _api.dio.patch(
        '/api/organizations/me',
        data: {
          if (name != null) 'name': name.trim(),
          'category': ?category,
          if (description != null) 'description': description.trim(),
          if (city != null) 'city': city.trim(),
          if (address != null) 'address': address.trim(),
          if (phone != null) 'phone': phone.trim(),
          if (workingHours != null)
            'workingHours': {
              for (final entry in workingHours.entries)
                entry.key: entry.value.toJson(),
            },
          'defaultSlotDuration': ?defaultSlotDuration,
          'advanceBookingDays': ?advanceBookingDays,
          'cancellationCutoffHours': ?cancellationCutoffHours,
          if (cancellationPolicyNote != null)
            'cancellationPolicyNote': cancellationPolicyNote.trim().isEmpty
                ? null
                : cancellationPolicyNote.trim(),
          'notifyOnNewBooking': ?notifyOnNewBooking,
          'notifyOnCancellation': ?notifyOnCancellation,
        },
      );
      final data = Map<String, dynamic>.from(response.data as Map);
      final organization = OrganizationModel.fromJson(
        Map<String, dynamic>.from(data['organization'] as Map),
      );
      _myOrganization = organization;
      _syncBlockedDates(organization);
      final index = _organizations.indexWhere(
        (item) => item.id == organization.id,
      );
      if (index != -1) {
        _organizations[index] = organization;
      } else {
        _organizations.insert(0, organization);
      }
      return organization;
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// GET `/api/organizations/me/blocked-dates`
  Future<List<BlockedDateModel>> fetchBlockedDates() async {
    try {
      final response = await _api.dio.get(
        '/api/organizations/me/blocked-dates',
      );
      final data = Map<String, dynamic>.from(response.data as Map);
      final blockedDates = (data['blockedDates'] as List? ?? const [])
          .map(
            (item) => BlockedDateModel.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList();
      _blockedDates
        ..clear()
        ..addAll(blockedDates);
      notifyListeners();
      return blockedDates;
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    }
  }

  /// POST `/api/organizations/me/blocked-dates`
  Future<BlockedDateModel> addBlockedDate({
    required String date,
    String? reason,
  }) async {
    try {
      final response = await _api.dio.post(
        '/api/organizations/me/blocked-dates',
        data: {
          'date': date,
          if (reason != null && reason.trim().isNotEmpty)
            'reason': reason.trim(),
        },
      );
      final data = Map<String, dynamic>.from(response.data as Map);
      final blockedDate = BlockedDateModel.fromJson(
        Map<String, dynamic>.from(data['blockedDate'] as Map),
      );
      _blockedDates
        ..add(blockedDate)
        ..sort((a, b) => a.date.compareTo(b.date));
      notifyListeners();
      return blockedDate;
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    }
  }

  /// DELETE `/api/organizations/me/blocked-dates/:id`
  Future<void> removeBlockedDate(int id) async {
    try {
      await _api.dio.delete('/api/organizations/me/blocked-dates/$id');
      _blockedDates.removeWhere((item) => item.id == id);
      notifyListeners();
    } on DioException catch (error) {
      throw Exception(_api.errorMessage(error));
    }
  }

  void _syncBlockedDates(OrganizationModel organization) {
    _blockedDates
      ..clear()
      ..addAll(organization.blockedDates);
  }
}
