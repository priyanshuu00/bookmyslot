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

String formatTimeRange(String startTime, String endTime) =>
    '$startTime – $endTime';
