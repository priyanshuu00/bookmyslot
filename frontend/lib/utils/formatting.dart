const List<String> _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const List<String> _weekdays = [
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
];

DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

/// `YYYY-MM-DD` for the given local date.
String formatIsoDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year.toString().padLeft(4, '0')}-$month-$day';
}

String todayIsoDate() => formatIsoDate(DateTime.now());

/// `YYYY-MM-DD` -> `Wed, 16 Dec 2026`. Falls back to the raw value.
String formatSlotDate(String isoDate) {
  final date = DateTime.tryParse(isoDate);
  if (date == null) return isoDate;
  return '${_weekdays[date.weekday - 1]}, ${date.day} '
      '${_months[date.month - 1]} ${date.year}';
}

/// Compact date label for filter chips: `Today`, `Tomorrow`, `Wed, 18 Dec`.
String formatSlotDateShort(String isoDate, {DateTime? now}) {
  final date = DateTime.tryParse(isoDate);
  if (date == null) return isoDate;
  final today = dateOnly(now ?? DateTime.now());
  final target = dateOnly(date);
  final days = DateTime.utc(
    target.year,
    target.month,
    target.day,
  ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
  if (days == 0) return 'Today';
  if (days == 1) return 'Tomorrow';
  final year = target.year == today.year ? '' : ' ${target.year}';
  return '${_weekdays[date.weekday - 1]}, ${date.day} '
      '${_months[date.month - 1]}$year';
}

/// Formats a `HH:MM` slot time as 12-hour (`2:30 PM`) or 24-hour (`14:30`).
String formatSlotTime(String hhmm, {required bool use24Hour}) {
  if (use24Hour) return hhmm;
  final parts = hhmm.split(':');
  final hour = parts.length == 2 ? int.tryParse(parts[0]) : null;
  if (hour == null || hour < 0 || hour > 23) return hhmm;
  final period = hour >= 12 ? 'PM' : 'AM';
  final hour12 = hour % 12 == 0 ? 12 : hour % 12;
  return '$hour12:${parts[1]} $period';
}

/// Formats a slot time range. Pass [use24Hour] for the customer preference;
/// omit it to keep the raw 24-hour values used on admin screens.
String formatTimeRange(String startTime, String endTime, {bool? use24Hour}) {
  if (use24Hour == null) return '$startTime – $endTime';
  return '${formatSlotTime(startTime, use24Hour: use24Hour)} – '
      '${formatSlotTime(endTime, use24Hour: use24Hour)}';
}
