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
  });

  final int id;
  final String name;
  final OrganizationCategory category;
  final String? description;
  final String city;
  final String? address;
  final String? phone;
  final int availableSlotsCount;

  factory OrganizationModel.fromJson(Map<String, dynamic> json) {
    return OrganizationModel(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? '',
      category: OrganizationCategory.fromApi(json['category'] as String?),
      description: json['description'] as String?,
      city: json['city'] as String? ?? '',
      address: json['address'] as String?,
      phone: json['phone'] as String?,
      availableSlotsCount: (json['availableSlotsCount'] as num?)?.toInt() ?? 0,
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
    };
  }
}
