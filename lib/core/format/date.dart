const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const _monthsLong = [
  'January', 'February', 'March', 'April', 'May', 'June', //
  'July', 'August', 'September', 'October', 'November', 'December',
];
const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// Section label for a day in a list: "Today", "Yesterday", "Mon, 17 Nov",
/// or "17 Nov 2025" when [day] is in a different year from [now].
String formatDayLabel(DateTime day, DateTime now) {
  final d = DateTime(day.year, day.month, day.day);
  final today = DateTime(now.year, now.month, now.day);
  final diff = today.difference(d).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  if (d.year != now.year) return '${d.day} ${_months[d.month - 1]} ${d.year}';
  return '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';
}

/// 12-hour time like "1:05 PM".
String formatTime(DateTime t) {
  final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final minute = t.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${t.hour < 12 ? 'AM' : 'PM'}';
}

/// Day and short month, e.g. "26 Nov".
String formatShortDate(DateTime d) => '${d.day} ${_months[d.month - 1]}';

/// Full month name, e.g. "November".
String formatMonth(DateTime month) => _monthsLong[month.month - 1];

/// Full date and time for detail screens: "17 Nov 2026, 1:05 PM".
String formatDateTime(DateTime t) =>
    '${t.day} ${_months[t.month - 1]} ${t.year}, ${formatTime(t)}';

/// Full weekday name, e.g. "Saturday".
String formatWeekday(DateTime d) => const [
  'Monday', 'Tuesday', 'Wednesday', 'Thursday', //
  'Friday', 'Saturday', 'Sunday',
][d.weekday - 1];

/// First and last day of a stretch, as short as it can be: "14 – 20
/// December", "28 Dec – 3 Jan".
String formatDateRange(DateTime first, DateTime last) =>
    first.month == last.month && first.year == last.year
    ? '${first.day} – ${last.day} ${formatMonth(last)}'
    : '${formatShortDate(first)} – ${formatShortDate(last)}';
