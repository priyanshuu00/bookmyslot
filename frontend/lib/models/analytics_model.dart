import 'booking_model.dart';

/// Attendance risk label derived from a customer's no-show count.
enum AttendanceFlag {
  normal('NORMAL'),
  warning('WARNING'),
  flagged('FLAGGED');

  const AttendanceFlag(this.apiValue);

  final String apiValue;

  static AttendanceFlag fromApi(String? value) {
    for (final flag in values) {
      if (flag.apiValue == value) return flag;
    }
    return AttendanceFlag.normal;
  }
}

class PopularTime {
  const PopularTime({required this.startTime, required this.count});

  final String startTime;
  final int count;

  factory PopularTime.fromJson(Map<String, dynamic> json) {
    return PopularTime(
      startTime: json['startTime'] as String? ?? '',
      count: _int(json['count']),
    );
  }
}

class AdminAnalytics {
  const AdminAnalytics({
    required this.totalAppointments,
    required this.confirmed,
    required this.checkedIn,
    required this.completed,
    required this.cancelled,
    required this.noShows,
    required this.attendanceRate,
    required this.noShowRate,
    required this.popularTimes,
    required this.flaggedCustomersCount,
  });

  final int totalAppointments;
  final int confirmed;
  final int checkedIn;
  final int completed;
  final int cancelled;
  final int noShows;
  final double attendanceRate;
  final double noShowRate;
  final List<PopularTime> popularTimes;
  final int flaggedCustomersCount;

  factory AdminAnalytics.fromJson(Map<String, dynamic> json) {
    final summary = _map(json['summary']);
    final popularTimes = json['popularTimes'];
    return AdminAnalytics(
      totalAppointments: _int(summary['totalAppointments']),
      confirmed: _int(summary['confirmed']),
      checkedIn: _int(summary['checkedIn']),
      completed: _int(summary['completed']),
      cancelled: _int(summary['cancelled']),
      noShows: _int(summary['noShows']),
      attendanceRate: _double(summary['attendanceRate']),
      noShowRate: _double(summary['noShowRate']),
      popularTimes: popularTimes is List
          ? popularTimes
                .map((item) => PopularTime.fromJson(_map(item)))
                .toList()
          : const [],
      flaggedCustomersCount: _int(json['flaggedCustomersCount']),
    );
  }
}

class NoShowCustomer {
  const NoShowCustomer({
    required this.userId,
    required this.name,
    required this.email,
    required this.totalBookings,
    required this.completed,
    required this.cancelled,
    required this.noShows,
    required this.flagStatus,
  });

  final int userId;
  final String name;
  final String email;
  final int totalBookings;
  final int completed;
  final int cancelled;
  final int noShows;
  final AttendanceFlag flagStatus;

  factory NoShowCustomer.fromJson(Map<String, dynamic> json) {
    return NoShowCustomer(
      userId: _int(json['userId']),
      name: json['name'] as String? ?? 'Unknown customer',
      email: json['email'] as String? ?? '',
      totalBookings: _int(json['totalBookings']),
      completed: _int(json['completed']),
      cancelled: _int(json['cancelled']),
      noShows: _int(json['noShows']),
      flagStatus: AttendanceFlag.fromApi(json['flagStatus'] as String?),
    );
  }
}

class NoShowReport {
  const NoShowReport({
    required this.warningThreshold,
    required this.flagThreshold,
    required this.records,
    required this.customers,
  });

  final int warningThreshold;
  final int flagThreshold;
  final List<Booking> records;
  final List<NoShowCustomer> customers;

  factory NoShowReport.fromJson(Map<String, dynamic> json) {
    final thresholds = _map(json['thresholds']);
    final records = json['records'];
    final customers = json['customerSummary'];
    return NoShowReport(
      warningThreshold: _int(thresholds['warning']),
      flagThreshold: _int(thresholds['flag']),
      records: records is List
          ? records.map((item) => Booking.fromJson(_map(item))).toList()
          : const [],
      customers: customers is List
          ? customers
                .map((item) => NoShowCustomer.fromJson(_map(item)))
                .toList()
          : const [],
    );
  }
}

class CustomerHistory {
  const CustomerHistory({
    required this.name,
    required this.email,
    required this.totalBookings,
    required this.completed,
    required this.cancelled,
    required this.noShows,
    required this.flagStatus,
    required this.bookings,
  });

  final String name;
  final String email;
  final int totalBookings;
  final int completed;
  final int cancelled;
  final int noShows;
  final AttendanceFlag flagStatus;
  final List<Booking> bookings;

  factory CustomerHistory.fromJson(Map<String, dynamic> json) {
    final customer = _map(json['customer']);
    final stats = _map(json['stats']);
    final bookings = json['bookings'];
    return CustomerHistory(
      name: customer['name'] as String? ?? 'Unknown customer',
      email: customer['email'] as String? ?? '',
      totalBookings: _int(stats['totalBookings']),
      completed: _int(stats['completed']),
      cancelled: _int(stats['cancelled']),
      noShows: _int(stats['noShows']),
      flagStatus: AttendanceFlag.fromApi(stats['flagStatus'] as String?),
      bookings: bookings is List
          ? bookings.map((item) => Booking.fromJson(_map(item))).toList()
          : const [],
    );
  }
}

int _int(Object? value) => value is num ? value.toInt() : 0;

double _double(Object? value) => value is num ? value.toDouble() : 0;

Map<String, dynamic> _map(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : const {};
