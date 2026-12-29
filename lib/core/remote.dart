import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'models.dart';

/// كل الشبكة بتعدي من هنا، وكل نداء له وقت نهائي. مفيش شاشة تستنى للأبد.
class Remote {
  Remote(this.client);

  final SupabaseClient client;

  static const Duration timeout = Duration(seconds: 9);

  Future<Map<String, dynamic>> fetchDataRaw() async {
    // كاسر كاش: الملف بيتولد من جديد كل شوية، والـ CDN بيسيب نسخة قديمة
    // لنفس المسار. من غيره التصحيح بيقعد مستخبي ورا نسخة قديمة.
    final bust = DateTime.now().millisecondsSinceEpoch;
    final res = await http
        .get(
          Uri.parse('${AppConfig.dataUrl}?v=$bust'),
          headers: const {'Accept': 'application/json', 'Cache-Control': 'no-cache'},
        )
        .timeout(timeout);
    if (res.statusCode != 200) {
      throw RemoteError('الملف رجع بحالة ${res.statusCode}');
    }
    final decoded = jsonDecode(utf8.decode(res.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const RemoteError('ملف البيانات مش مفهوم');
    }
    return decoded;
  }

  /// الحالة الحية من جدول fd_scores نفسه: بيتكتب كل دقيقتين، ومفتوح للقراءة
  /// بالمفتاح اللي التطبيق شايله. طلب واحد لكل الجدول (بيانات يومين)، مش طلب
  /// لكل مباراة.
  Future<Map<String, LiveState>> fetchLive() async {
    final rows = await client
        .from('fd_scores')
        .select('slug,status,home,away')
        .timeout(timeout);
    final out = <String, LiveState>{};
    for (final row in _rows(rows)) {
      final slug = '${row['slug'] ?? ''}';
      if (slug.isEmpty) continue;
      out[slug] = LiveState.fromJson(row);
    }
    return out;
  }

  List<Map<String, dynamic>> _rows(dynamic data) {
    if (data is List) {
      return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    return const [];
  }

  Future<Map<String, Broadcast>> broadcasts() async {
    final rows = await client
        .from('broadcasts')
        .select('slug,channel,url')
        .timeout(timeout);
    final out = <String, Broadcast>{};
    for (final row in _rows(rows)) {
      final b = Broadcast.fromRow(row);
      if (b.slug.isNotEmpty) out[b.slug] = b;
    }
    return out;
  }

  Future<List<NewsItem>> manualNews() async {
    final rows = await client
        .from('news')
        .select('id,title,body,source,hidden,created_at')
        .order('created_at', ascending: false)
        .timeout(timeout);
    return _rows(rows)
        .where((r) => (r['source'] ?? 'manual') == 'manual' && r['hidden'] != true)
        .map(NewsItem.fromRow)
        .toList();
  }

  Future<Set<String>> hiddenNewsKeys() async {
    final rows = await client.from('news_hidden').select('key,hidden').timeout(timeout);
    return _rows(rows)
        .where((r) => r['hidden'] == true)
        .map((r) => '${r['key'] ?? ''}')
        .where((k) => k.isNotEmpty)
        .toSet();
  }

  Future<SiteSettings> settings() async {
    final rows = await client
        .from('settings')
        .select('site_name,tagline,contact_line,live_enabled')
        .eq('id', 'site')
        .timeout(timeout);
    final list = _rows(rows);
    if (list.isEmpty) return SiteSettings();
    return SiteSettings.fromRow(list.first);
  }
}

class RemoteError implements Exception {
  const RemoteError(this.message);
  final String message;

  @override
  String toString() => message;
}
