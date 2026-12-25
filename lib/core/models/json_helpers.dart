String pickLocaleText(dynamic value, String lang) {
  if (value == null) return '';
  if (value is String) return value.trim();
  if (value is Map) {
    final primary = value[lang]?.toString().trim() ?? '';
    if (primary.isNotEmpty) return primary;
    final ar = value['ar']?.toString().trim() ?? '';
    if (ar.isNotEmpty) return ar;
    final en = value['en']?.toString().trim() ?? '';
    if (en.isNotEmpty) return en;
    for (final v in value.values) {
      final s = v?.toString().trim() ?? '';
      if (s.isNotEmpty) return s;
    }
    return '';
  }
  return value.toString().trim();
}

String formatDfwDateTime(String? raw, String lang, {DateTime? now}) {
  if (raw == null) return '';
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '';
  final parsed = DateTime.tryParse(trimmed);
  if (parsed == null) return trimmed;

  final dt = parsed.toLocal();
  final current = now ?? DateTime.now();
  final diff = current.difference(dt);

  if (!diff.isNegative) {
    if (diff.inSeconds < 60) {
      return lang == 'ar' ? 'الآن' : 'Just now';
    }
    if (diff.inMinutes < 60) {
      final m = diff.inMinutes;
      if (lang == 'ar') {
        if (m == 1) return 'منذ دقيقة';
        if (m == 2) return 'منذ دقيقتين';
        if (m <= 10) return 'منذ $m دقائق';
        return 'منذ $m دقيقة';
      }
      return m == 1 ? '1 min ago' : '$m mins ago';
    }
    if (diff.inHours < 24) {
      final h = diff.inHours;
      if (lang == 'ar') {
        if (h == 1) return 'منذ ساعة';
        if (h == 2) return 'منذ ساعتين';
        if (h <= 10) return 'منذ $h ساعات';
        return 'منذ $h ساعة';
      }
      return h == 1 ? '1 hr ago' : '$h hrs ago';
    }
    if (diff.inDays < 7) {
      final d = diff.inDays;
      if (lang == 'ar') {
        if (d == 1) return 'منذ يوم';
        if (d == 2) return 'منذ يومين';
        return 'منذ $d أيام';
      }
      return d == 1 ? '1 day ago' : '$d days ago';
    }
  }

  const monthsEn = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final minStr = dt.minute.toString().padLeft(2, '0');
  final isPm = dt.hour >= 12;
  final period = lang == 'ar' ? (isPm ? 'م' : 'ص') : (isPm ? 'PM' : 'AM');
  final timeStr = '$hour12:$minStr $period';

  if (lang == 'ar') {
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    return '$day/$month/${dt.year} · $timeStr';
  }
  return '${dt.day} ${monthsEn[dt.month - 1]} ${dt.year} · $timeStr';
}

double? toDoubleOrNull(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString());
}

int toIntValue(dynamic v, [int fallback = 0]) {
  if (v == null) return fallback;
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString()) ?? fallback;
}

int? toIntOrNull(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString());
}
