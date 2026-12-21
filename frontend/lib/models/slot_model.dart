import 'organization_model.dart';

enum SlotStatus {
  available('AVAILABLE', 'Available'),
  booked('BOOKED', 'Booked');

  const SlotStatus(this.apiValue, this.label);

  /// Value stored by the backend (`AVAILABLE` / `BOOKED`).
  final String apiValue;

  /// Human-readable name for the UI.
  final String label;

  static SlotStatus fromApi(String value) {
    for (final status in values) {
      if (status.apiValue == value) return status;
    }
    return SlotStatus.available;
  }
}

class Slot {
  const Slot({
    required this.id,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.status,
    this.mode = 'IN_PERSON',
    this.hasBookings = false,
    this.organizationId,
    this.organization,
    this.serviceName,
    this.price,
  });

  final int id;

  /// Calendar date as `YYYY-MM-DD`.
  final String date;

  /// 24-hour start time as `HH:MM`.
  final String startTime;

  /// 24-hour end time as `HH:MM`.
  final String endTime;

  final SlotStatus status;

  /// `IN_PERSON` or `ONLINE`.
  final String mode;

  bool get isOnline => mode == 'ONLINE';

  /// True when any booking (confirmed or cancelled) references this slot.
  /// The backend refuses to delete slots with existing bookings.
  final bool hasBookings;

  final int? organizationId;
  final OrganizationModel? organization;
  final String? serviceName;
  final int? price;

  String? get formattedPrice =>
      price == null ? null : (price == 0 ? 'Free' : '₹$price');

  Slot copyWith({
    int? id,
    String? date,
    String? startTime,
    String? endTime,
    SlotStatus? status,
    String? mode,
    bool? hasBookings,
    int? organizationId,
    OrganizationModel? organization,
    String? serviceName,
    int? price,
  }) {
    return Slot(
      id: id ?? this.id,
      date: date ?? this.date,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      status: status ?? this.status,
      mode: mode ?? this.mode,
      hasBookings: hasBookings ?? this.hasBookings,
      organizationId: organizationId ?? this.organizationId,
      organization: organization ?? this.organization,
      serviceName: serviceName ?? this.serviceName,
      price: price ?? this.price,
    );
  }

  factory Slot.fromJson(Map<String, dynamic> json) {
    final organization = json['organization'] == null
        ? null
        : OrganizationModel.fromJson(
            Map<String, dynamic>.from(json['organization'] as Map),
          );
    return Slot(
      id: (json['id'] as num).toInt(),
      date: _firstTen(json['date'] as String),
      startTime: _firstFive(json['startTime'] as String),
      endTime: _firstFive(json['endTime'] as String),
      status: SlotStatus.fromApi(json['status'] as String? ?? 'AVAILABLE'),
      mode: json['mode'] as String? ?? 'IN_PERSON',
      hasBookings: json['hasBookings'] as bool? ?? false,
      organizationId:
          (json['organizationId'] as num?)?.toInt() ?? organization?.id,
      organization: organization,
      serviceName: json['serviceName'] as String?,
      price: (json['price'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date,
      'startTime': startTime,
      'endTime': endTime,
      'status': status.apiValue,
      'mode': mode,
      'hasBookings': hasBookings,
      if (organizationId != null) 'organizationId': organizationId,
      if (organization != null) 'organization': organization!.toJson(),
      if (serviceName != null) 'serviceName': serviceName,
      if (price != null) 'price': price,
    };
  }

  // Prisma returns `date` as an ISO timestamp (2026-12-16T00:00:00.000Z).
  static String _firstTen(String value) =>
      value.length > 10 ? value.substring(0, 10) : value;

  static String _firstFive(String value) =>
      value.length > 5 ? value.substring(0, 5) : value;
}

/// An available slot ranked by the backend with a human-readable reason.
class RecommendedSlot {
  const RecommendedSlot({
    required this.slot,
    required this.score,
    required this.reason,
  });

  final Slot slot;
  final int score;
  final String reason;

  factory RecommendedSlot.fromJson(Map<String, dynamic> json) {
    return RecommendedSlot(
      slot: Slot.fromJson(json),
      score: (json['score'] as num?)?.round() ?? 0,
      reason: json['reason'] as String? ?? '',
    );
  }
}
