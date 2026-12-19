/// Time-gated video meeting access for an online booking.
class MeetingAccessModel {
  const MeetingAccessModel({
    required this.unlocked,
    required this.status,
    this.unlockAt,
    this.expiresAt,
    this.unlocksInSeconds,
    this.meetingUrl,
    this.message,
  });

  final bool unlocked;
  final String status;
  final DateTime? unlockAt;
  final DateTime? expiresAt;
  final int? unlocksInSeconds;
  final String? meetingUrl;
  final String? message;

  factory MeetingAccessModel.fromJson(Map<String, dynamic> json) {
    return MeetingAccessModel(
      unlocked: json['unlocked'] as bool? ?? false,
      status: json['status'] as String? ?? 'LOCKED',
      unlockAt: DateTime.tryParse(json['unlockAt'] as String? ?? ''),
      expiresAt: DateTime.tryParse(json['expiresAt'] as String? ?? ''),
      unlocksInSeconds: (json['unlocksInSeconds'] as num?)?.toInt(),
      meetingUrl: json['meetingUrl'] as String?,
      message: json['message'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'unlocked': unlocked,
      'status': status,
      if (unlockAt != null) 'unlockAt': unlockAt!.toIso8601String(),
      if (expiresAt != null) 'expiresAt': expiresAt!.toIso8601String(),
      if (unlocksInSeconds != null) 'unlocksInSeconds': unlocksInSeconds,
      if (meetingUrl != null) 'meetingUrl': meetingUrl,
      if (message != null) 'message': message,
    };
  }
}
