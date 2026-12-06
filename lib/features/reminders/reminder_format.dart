const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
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

String formatClock(DateTime when) {
  final hour = when.hour % 12 == 0 ? 12 : when.hour % 12;
  final minute = when.minute.toString().padLeft(2, '0');
  final suffix = when.hour < 12 ? 'AM' : 'PM';
  return '$hour:$minute $suffix';
}

/// Human-friendly reminder label: "Today · 6:30 PM", "Tomorrow · 9:00 AM",
/// "Fri · 9:00 AM" or "Dec 8 · 9:00 AM".
String formatReminder(DateTime when, {DateTime? now}) {
  final reference = now ?? DateTime.now();
  final today = DateTime(reference.year, reference.month, reference.day);
  final day = DateTime(when.year, when.month, when.day);
  final diff = day.difference(today).inDays;

  if (diff == 0) return 'Today · ${formatClock(when)}';
  if (diff == 1) return 'Tomorrow · ${formatClock(when)}';
  if (diff > 1 && diff < 7) {
    return '${_weekdays[when.weekday - 1]} · ${formatClock(when)}';
  }
  return '${_months[when.month - 1]} ${when.day} · ${formatClock(when)}';
}

bool isReminderOverdue(DateTime when, {DateTime? now}) {
  return when.isBefore(now ?? DateTime.now());
}
