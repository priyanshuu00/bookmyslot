enum OrganizationCategory {
  clinic('CLINIC', 'Clinic'),
  salon('SALON', 'Salon'),
  consulting('CONSULTING', 'Consulting'),
  fitness('FITNESS', 'Fitness'),
  education('EDUCATION', 'Education'),
  other('OTHER', 'Other');

  const OrganizationCategory(this.apiValue, this.label);

  /// Value stored by the backend (`CLINIC`, `SALON`, etc.).
  final String apiValue;

  /// Human-readable name for the UI.
  final String label;

  static OrganizationCategory fromApi(String? value) {
    for (final category in values) {
      if (category.apiValue == value) return category;
    }
    return OrganizationCategory.other;
  }
}

/// Day keys used by the backend's `workingHours` JSON map.
const List<String> workingDayKeys = [
  'mon',
  'tue',
  'wed',
  'thu',
  'fri',
  'sat',
  'sun',
];

/// Opening hours for one weekday; times are 24-hour `HH:MM` strings.
class WorkingDayHours {
  const WorkingDayHours({
    required this.enabled,
    required this.open,
    required this.close,
  });

  final bool enabled;
  final String open;
  final String close;

  factory WorkingDayHours.fromJson(Map<String, dynamic> json) {
    return WorkingDayHours(
      enabled: json['enabled'] as bool? ?? false,
      open: json['open'] as String? ?? '09:00',
      close: json['close'] as String? ?? '18:00',
    );
  }

  Map<String, dynamic> toJson() => {
    'enabled': enabled,
    'open': open,
    'close': close,
  };
}

/// A date the organization has blocked; [reason] is private to the owner.
class BlockedDateModel {
  const BlockedDateModel({required this.id, required this.date, this.reason});

  final int id;
  final String date;
  final String? reason;

  factory BlockedDateModel.fromJson(Map<String, dynamic> json) {
    final rawDate = json['date'] as String? ?? '';
    return BlockedDateModel(
      id: (json['id'] as num).toInt(),
      date: rawDate.split('T').first,
      reason: (json['reason'] as String?)?.trim().isEmpty ?? true
          ? null
          : (json['reason'] as String).trim(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date,
    if (reason != null) 'reason': reason,
  };
}

/// A business that publishes appointment slots.
///
/// The same model carries full organization details and the summaries embedded
/// in users, slots, and bookings; omitted fields stay empty.
class OrganizationModel {
  const OrganizationModel({
    required this.id,
    required this.name,
    required this.category,
    required this.city,
    this.description,
    this.address,
    this.phone,
    this.availableSlotsCount = 0,
    this.workingHours,
    this.defaultSlotDuration = 30,
    this.advanceBookingDays = 30,
    this.cancellationCutoffHours = 0,
    this.cancellationPolicyNote,
    this.notifyOnNewBooking = true,
    this.notifyOnCancellation = true,
    this.blockedDates = const [],
    this.businessCode,
  });

  final int id;
  final String name;
  final OrganizationCategory category;
  final String? description;
  final String city;
  final String? address;
  final String? phone;
  final int availableSlotsCount;
  final Map<String, WorkingDayHours>? workingHours;
  final int defaultSlotDuration;
  final int advanceBookingDays;
  final int cancellationCutoffHours;
  final String? cancellationPolicyNote;
  final bool notifyOnNewBooking;
  final bool notifyOnCancellation;
  final List<BlockedDateModel> blockedDates;
  final String? businessCode;

  factory OrganizationModel.fromJson(Map<String, dynamic> json) {
    final rawHours = json['workingHours'];
    final rawBlockedDates = json['blockedDates'];
    return OrganizationModel(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? '',
      category: OrganizationCategory.fromApi(json['category'] as String?),
      description: json['description'] as String?,
      city: json['city'] as String? ?? '',
      address: json['address'] as String?,
      phone: json['phone'] as String?,
      availableSlotsCount: (json['availableSlotsCount'] as num?)?.toInt() ?? 0,
      workingHours: rawHours is Map
          ? {
              for (final entry in rawHours.entries)
                entry.key.toString(): WorkingDayHours.fromJson(
                  Map<String, dynamic>.from(entry.value as Map),
                ),
            }
          : null,
      defaultSlotDuration: (json['defaultSlotDuration'] as num?)?.toInt() ?? 30,
      advanceBookingDays: (json['advanceBookingDays'] as num?)?.toInt() ?? 30,
      cancellationCutoffHours:
          (json['cancellationCutoffHours'] as num?)?.toInt() ?? 0,
      cancellationPolicyNote: json['cancellationPolicyNote'] as String?,
      notifyOnNewBooking: json['notifyOnNewBooking'] as bool? ?? true,
      notifyOnCancellation: json['notifyOnCancellation'] as bool? ?? true,
      blockedDates: rawBlockedDates is List
          ? rawBlockedDates
                .map(
                  (item) => BlockedDateModel.fromJson(
                    Map<String, dynamic>.from(item as Map),
                  ),
                )
                .toList()
          : const [],
      businessCode: json['businessCode'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category.apiValue,
      'description': description,
      'city': city,
      'address': address,
      'phone': phone,
      'availableSlotsCount': availableSlotsCount,
      'workingHours': workingHours?.map(
        (key, value) => MapEntry(key, value.toJson()),
      ),
      'defaultSlotDuration': defaultSlotDuration,
      'advanceBookingDays': advanceBookingDays,
      'cancellationCutoffHours': cancellationCutoffHours,
      'cancellationPolicyNote': cancellationPolicyNote,
      'notifyOnNewBooking': notifyOnNewBooking,
      'notifyOnCancellation': notifyOnCancellation,
      'blockedDates': blockedDates.map((item) => item.toJson()).toList(),
      'businessCode': businessCode,
    };
  }
}
