class MytTime {
  static const List<String> _months = <String>[
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static DateTime? parse(String? raw) {
    if (raw == null) return null;
    final value = raw.trim();
    if (value.isEmpty) return null;

    try {
      return DateTime.parse(value).toLocal();
    } catch (_) {
      try {
        return DateTime.parse(value.replaceFirst(' ', 'T')).toLocal();
      } catch (_) {
        return null;
      }
    }
  }

  static String formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = _months[local.month - 1];
    final year = local.year.toString();

    final hour24 = local.hour;
    final minute = local.minute.toString().padLeft(2, '0');
    final suffix = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = ((hour24 + 11) % 12) + 1;

    return '$day $month $year • $hour12:$minute $suffix';
  }

  static String formatFromString(String? raw, {String fallback = '-'}) {
    final dt = parse(raw);
    if (dt == null) return fallback;
    return formatDateTime(dt);
  }
}