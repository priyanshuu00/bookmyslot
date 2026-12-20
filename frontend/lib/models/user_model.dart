import 'organization_model.dart';

enum UserRole {
  user('USER', 'User'),
  admin('ADMIN', 'Admin');

  const UserRole(this.apiValue, this.label);

  /// Value stored by the backend (`USER` / `ADMIN`).
  final String apiValue;

  /// Human-readable name for the UI.
  final String label;

  static UserRole fromApi(String value) {
    for (final role in values) {
      if (role.apiValue == value) return role;
    }
    return UserRole.user;
  }
}

class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.createdAt,
    this.organization,
    this.emailNotifications = true,
  });

  final int id;
  final String name;
  final String email;
  final UserRole role;
  final DateTime createdAt;
  final OrganizationModel? organization;
  final bool emailNotifications;

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
      email: json['email'] as String,
      role: UserRole.fromApi(json['role'] as String? ?? 'USER'),
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      organization: json['organization'] == null
          ? null
          : OrganizationModel.fromJson(
              Map<String, dynamic>.from(json['organization'] as Map),
            ),
      emailNotifications: json['emailNotifications'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role.apiValue,
      'createdAt': createdAt.toIso8601String(),
      if (organization != null) 'organization': organization!.toJson(),
      'emailNotifications': emailNotifications,
    };
  }
}
