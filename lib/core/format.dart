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
