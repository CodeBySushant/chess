const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String _two(int n) => n.toString().padLeft(2, '0');

/// "Today 14:05", "Yesterday 09:30", "12 Dec 14:05", or "12 Dec 2025" for other years.
String formatWhen(DateTime t, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  final day = DateTime(t.year, t.month, t.day);
  final time = '${_two(t.hour)}:${_two(t.minute)}';
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Today $time';
  if (diff == 1) return 'Yesterday $time';
  if (t.year == n.year) return '${t.day} ${_months[t.month - 1]} $time';
  return '${t.day} ${_months[t.month - 1]} ${t.year}';
}

/// "Good morning" / "Good afternoon" / "Good evening".
String greeting([DateTime? now]) {
  final h = (now ?? DateTime.now()).hour;
  if (h < 5) return 'Good evening';
  if (h < 12) return 'Good morning';
  if (h < 17) return 'Good afternoon';
  return 'Good evening';
}

/// "just now", "5m ago", "2h ago", "3d ago", then a date.
String timeAgo(DateTime t, {DateTime? now}) {
  final d = (now ?? DateTime.now()).difference(t);
  if (d.inMinutes < 1) return 'just now';
  if (d.inMinutes < 60) return '${d.inMinutes}m ago';
  if (d.inHours < 24) return '${d.inHours}h ago';
  if (d.inDays < 7) return '${d.inDays}d ago';
  return '${t.day} ${_months[t.month - 1]}';
}

/// "Dec 2026".
String monthYear(DateTime t) => '${_months[t.month - 1]} ${t.year}';
