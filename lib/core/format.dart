/// تنسيق التواريخ والأرقام بالعربي من غير أي باكدج زيادة.
const List<String> _months = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

const List<String> _weekdays = [
  'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد',
];

String arDate(String iso) {
  final d = DateTime.tryParse(iso);
  if (d == null) return iso;
  return '${d.day} ${_months[d.month - 1]} ${d.year}';
}

String arWeekday(String iso) {
  final d = DateTime.tryParse(iso);
  if (d == null) return '';
  return _weekdays[d.weekday - 1];
}

String arShortDate(String iso) {
  final d = DateTime.tryParse(iso);
  if (d == null) return iso;
  return '${d.day} ${_months[d.month - 1]}';
}

/// "آخر تحديث" بلغة صريحة: قبل كام دقيقة/ساعة.
String freshness(String? iso, {DateTime? now}) {
  final d = DateTime.tryParse(iso ?? '');
  if (d == null) return 'غير معروف';
  final diff = (now ?? DateTime.now().toUtc()).difference(d.toUtc());
  if (diff.inMinutes < 2) return 'دلوقتي';
  if (diff.inMinutes < 60) return 'قبل ${diff.inMinutes} دقيقة';
  if (diff.inHours < 24) return 'قبل ${diff.inHours} ساعة';
  return 'قبل ${diff.inDays} يوم';
}

/// بيرجّع الوقت بصيغة 24 ساعة "16:00" سواء جاله "16:00" أو "4:00 م".
String hhmm(String time) {
  final raw = time.trim();
  if (raw.isEmpty) return '';
  final m = RegExp(r'^(\d{1,2}):(\d{2})\s*(ص|م)?$').firstMatch(raw);
  if (m == null) return raw;
  var hour = int.parse(m.group(1)!);
  final minute = m.group(2)!;
  final period = m.group(3);
  if (period == 'م' && hour < 12) hour += 12;
  if (period == 'ص' && hour == 12) hour = 0;
  return '${hour.toString().padLeft(2, '0')}:$minute';
}

bool isHttp(String url) => url.startsWith('http://') || url.startsWith('https://');

/// منع أي محاولة لعرض حاجة غير http(s) كرابط مشاهدة.
String? safeUrl(String url) => isHttp(url.trim()) ? url.trim() : null;

String timeLabel(String time) => time.isEmpty ? '—' : time;

const String _westDigits = '0123456789';
const String _arDigitsChars = '٠١٢٣٤٥٦٧٨٩';

String _toArabicDigits(String input) {
  final buffer = StringBuffer();
  for (final ch in input.split('')) {
    final i = _westDigits.indexOf(ch);
    buffer.write(i >= 0 ? _arDigitsChars[i] : ch);
  }
  return buffer.toString();
}

/// 16:00 → ٤:٠٠ م. بياخد نفس الساعة اللي الموقع بيعرضها، من غير أي تحويل تاني.
String arTime(String time) {
  final raw = time.trim();
  if (raw.isEmpty) return '—';
  // الموقع بقى يبعت الوقت مجهّز (4:00 م). بنعرضه زي ما هو عشان الشكلين ما يختلفوش.
  if (raw.contains('ص') || raw.contains('م')) return raw;
  final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(raw);
  if (m == null) return raw;
  final hour = int.parse(m.group(1)!);
  final minute = m.group(2)!;
  final period = hour < 12 ? 'ص' : 'م';
  var hour12 = hour % 12;
  if (hour12 == 0) hour12 = 12;
  return '${_toArabicDigits('$hour12')}:${_toArabicDigits(minute)} $period';
}

String hashKey(String title) {
  var h = 2166136261;
  for (final code in title.codeUnits) {
    h ^= code;
    h = (h * 16777619) & 0xFFFFFFFF;
  }
  return h.toRadixString(16);
}

// ───────────────────────── أيام المباريات (بتوقيت القاهرة) ─────────────────────────

/// آخر يوم في الشهر بيوافق weekday (DateTime.monday = 1 ... DateTime.sunday = 7).
int _lastWeekdayDay(int year, int month, int weekday) {
  final firstOfNext = month == 12 ? DateTime.utc(year + 1, 1, 1) : DateTime.utc(year, month + 1, 1);
  var day = firstOfNext.subtract(const Duration(days: 1));
  while (day.weekday != weekday) {
    day = day.subtract(const Duration(days: 1));
  }
  return day.day;
}

/// فرق القاهرة عن UTC في لحظة معينة: +3 في التوقيت الصيفي المصري
/// (من آخر جمعة في أبريل لآخر خميس في أكتوبر)، و+2 باقي السنة.
Duration cairoOffset(DateTime utc) {
  final u = utc.toUtc();
  for (final year in [u.year - 1, u.year, u.year + 1]) {
    final startLocal = DateTime.utc(year, 4, _lastWeekdayDay(year, 4, DateTime.friday));
    final endLocal = DateTime.utc(year, 10, _lastWeekdayDay(year, 10, DateTime.thursday) + 1);
    // الحدود بتوقيت محلي عند منتصف الليل، فبنحولها لـ UTC بالساعة اللي قبلها.
    final startUtc = startLocal.subtract(const Duration(hours: 2));
    final endUtc = endLocal.subtract(const Duration(hours: 3));
    if (!u.isBefore(startUtc) && u.isBefore(endUtc)) return const Duration(hours: 3);
  }
  return const Duration(hours: 2);
}

/// الساعة والتاريخ في القاهرة دلوقتي، كوقت حائط (مش UTC) عشان التاريخ
/// ما يقلبش يوم ورا أو قبل بسبب فرق التوقيت.
DateTime cairoNow() => DateTime.now().toUtc().add(cairoOffset(DateTime.now().toUtc()));

/// 2026-12-28
String isoDay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// تاريخ القاهرة النهاردة بصيغة 2026-12-28.
String cairoTodayIso() => isoDay(cairoNow());

DateTime? parseIsoDay(String iso) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(iso.trim());
  if (m == null) return null;
  final d = DateTime.utc(int.parse(m.group(1)!), int.parse(m.group(2)!), int.parse(m.group(3)!));
  return isoDay(d) == iso.trim() ? d : null;
}

/// يوم بعيد أو قريب بكام يوم من تاريخ ISO.
String shiftIsoDay(String iso, int days) {
  final d = parseIsoDay(iso);
  if (d == null) return iso;
  return isoDay(d.add(Duration(days: days)));
}

String _toWestDigits(String input) {
  final buffer = StringBuffer();
  for (final ch in input.split('')) {
    final i = _arDigitsChars.indexOf(ch);
    buffer.write(i >= 0 ? _westDigits[i] : ch);
  }
  return buffer.toString();
}

/// بيقرا تاريخ مكتوب بإيد المستخدم ويرجّع ISO، أو null لو مش مفهوم.
/// بيقبل: 28/12/2026 · 28-12-2026 · 28.12.2026 · 2026-12-28 · 28/12 (سنة النهاردة)
/// وأرقام عربية (٢٨/١٢/٢٠٢٦).
String? parseTypedDate(String input, {String? todayIso}) {
  final raw = _toWestDigits(input.trim());
  if (raw.isEmpty) return null;
  final today = parseIsoDay(todayIso ?? cairoTodayIso()) ?? DateTime.utc(2000);
  final parts = raw.split(RegExp(r'[/\-.\s]+')).where((p) => p.isNotEmpty).toList();
  if (parts.length < 2 || parts.length > 3) return null;
  final nums = parts.map(int.tryParse).toList();
  if (nums.any((n) => n == null)) return null;

  int day;
  int month;
  int year;
  if (parts.length == 2) {
    // 28/12 — السنة الحالية، ولو اليوم ده عدّى بفترة بنستخدم السنة اللي جاية
    day = nums[0]!;
    month = nums[1]!;
    year = today.year;
  } else if (parts[0].length == 4) {
    year = nums[0]!;
    month = nums[1]!;
    day = nums[2]!;
  } else {
    day = nums[0]!;
    month = nums[1]!;
    final short = nums[2]!;
    year = short < 100 ? 2000 + short : short;
  }
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  final candidate = DateTime.utc(year, month, day);
  if (candidate.month != month || candidate.day != day) return null;
  if (parts.length == 2) {
    final todayDate = DateTime.utc(today.year, today.month, today.day);
    if (candidate.isBefore(todayDate.subtract(const Duration(days: 30)))) {
      return isoDay(DateTime.utc(today.year + 1, month, day));
    }
  }
  return isoDay(candidate);
}

/// الأحد 28 ديسمبر 2026
String arFullDate(String iso) {
  final d = parseIsoDay(iso);
  if (d == null) return iso;
  final weekday = _weekdays[d.weekday - 1];
  return '$weekday ${d.day} ${_months[d.month - 1]} ${d.year}';
}

/// 28 ديسمبر
String arDayMonth(String iso) {
  final d = parseIsoDay(iso);
  if (d == null) return iso;
  return '${d.day} ${_months[d.month - 1]}';
}

/// 'اليوم' / 'أمس' / 'غداً' أو null لو اليوم بعيد.
String? relativeDayLabel(String iso, String todayIso) {
  final d = parseIsoDay(iso);
  final t = parseIsoDay(todayIso);
  if (d == null || t == null) return null;
  final diff = d.difference(t).inDays;
  if (diff == 0) return 'اليوم';
  if (diff == -1) return 'أمس';
  if (diff == 1) return 'غداً';
  return null;
}
