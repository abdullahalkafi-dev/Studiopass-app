/// "Today, 12:04 PM" / "Yesterday, 9:30 AM" / "Tomorrow, 6:00 AM" / "2 Nov, 9:30 AM" in the PHONE's own time zone.
/// The API sends UTC timestamps; showing their raw hour put a listener in Uganda 3 hours behind.
String formatDayTime(DateTime dt, {DateTime? now}) {
  final local = dt.toLocal();
  final today = now ?? DateTime.now();
  final h = local.hour;
  final h12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
  final time = '$h12:${local.minute.toString().padLeft(2, '0')} ${h >= 12 ? 'PM' : 'AM'}';

  final day = DateTime(local.year, local.month, local.day);
  final todayDay = DateTime(today.year, today.month, today.day);
  final diff = todayDay.difference(day).inDays;
  if (diff == 0) return 'Today, $time';
  if (diff == 1) return 'Yesterday, $time';
  if (diff == -1) return 'Tomorrow, $time';
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${local.day} ${months[local.month - 1]}, $time';
}
