import 'slot_model.dart';
import 'user_model.dart';

enum BookingStatus {
  confirmed('CONFIRMED', 'Confirmed'),
  checkedIn('CHECKED_IN', 'Checked In'),
  completed('COMPLETED', 'Completed'),
  cancelled('CANCELLED', 'Cancelled'),
  noShow('NO_SHOW', 'No Show');

  const BookingStatus(this.apiValue, this.label);

  /// Value stored by the backend (`CONFIRMED`, `CANCELLED`, etc.).
  final String apiValue;

  /// Human-readable name for the UI.
  final String label;

  static BookingStatus fromApi(String value) {
    for (final status in values) {
      if (status.apiValue == value) return status;
    }
    return BookingStatus.confirmed;
  }
}

class Booking {
  const Booking({
    required this.id,
    required this.userId,
    required this.slotId,
    required this.status,
    required this.createdAt,
    this.rescheduledCount = 0,
    this.slot,
    this.user,
    this.qrToken,
    this.checkedInAt,
    this.completedAt,
    this.noShowAt,
  });

  static const int maxReschedules = 2;

  final int id;
  final int userId;
  final int slotId;
  final BookingStatus status;
  final DateTime createdAt;
  final int rescheduledCount;

  /// Included by the backend on booking responses when relations are loaded.
  final Slot? slot;
  final User? user;

  final String? qrToken;
  final DateTime? checkedInAt;
  final DateTime? completedAt;
  final DateTime? noShowAt;

  Booking copyWith({
    int? id,
    int? userId,
    int? slotId,
    BookingStatus? status,
    DateTime? createdAt,
    int? rescheduledCount,
    Slot? slot,
    User? user,
    String? qrToken,
    DateTime? checkedInAt,
    DateTime? completedAt,
    DateTime? noShowAt,
  }) {
    return Booking(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      slotId: slotId ?? this.slotId,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      rescheduledCount: rescheduledCount ?? this.rescheduledCount,
      slot: slot ?? this.slot,
      user: user ?? this.user,
      qrToken: qrToken ?? this.qrToken,
      checkedInAt: checkedInAt ?? this.checkedInAt,
      completedAt: completedAt ?? this.completedAt,
      noShowAt: noShowAt ?? this.noShowAt,
    );
  }

  factory Booking.fromJson(Map<String, dynamic> json) {
    return Booking(
      id: (json['id'] as num).toInt(),
      userId: (json['userId'] as num).toInt(),
      slotId: (json['slotId'] as num).toInt(),
      status: BookingStatus.fromApi(json['status'] as String? ?? 'CONFIRMED'),
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      rescheduledCount: (json['rescheduledCount'] as num?)?.toInt() ?? 0,
      slot: json['slot'] == null
          ? null
          : Slot.fromJson(Map<String, dynamic>.from(json['slot'] as Map)),
      user: json['user'] == null
          ? null
          : User.fromJson(Map<String, dynamic>.from(json['user'] as Map)),
      qrToken: json['qrToken'] as String?,
      checkedInAt: DateTime.tryParse(json['checkedInAt'] as String? ?? ''),
      completedAt: DateTime.tryParse(json['completedAt'] as String? ?? ''),
      noShowAt: DateTime.tryParse(json['noShowAt'] as String? ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'slotId': slotId,
      'status': status.apiValue,
      'createdAt': createdAt.toIso8601String(),
      'rescheduledCount': rescheduledCount,
      if (slot != null) 'slot': slot!.toJson(),
      if (user != null) 'user': user!.toJson(),
      if (qrToken != null) 'qrToken': qrToken,
      if (checkedInAt != null) 'checkedInAt': checkedInAt!.toIso8601String(),
      if (completedAt != null) 'completedAt': completedAt!.toIso8601String(),
      if (noShowAt != null) 'noShowAt': noShowAt!.toIso8601String(),
    };
  }
}
