import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config.dart';
import '../core/models.dart';

/// كل النداءات اللي أدمن التطبيق بيعملها. القراءة عامة، والكتابة مسموحة
/// لحساب المالك بس (RLS على السيرفر، مش على التطبيق).
class AdminApi {
  AdminApi(this.client);

  final SupabaseClient client;

  /// عميل تاني من غير جلسة: بيقرأ زي الزائر بالظبط. جدول الروابط بيسمح
  /// بالقراءة للزائر، والكتابة بس لحساب المالك — فالقراءة بتعدي من هنا.
  static final SupabaseClient _reader =
      SupabaseClient(AppConfig.supabaseUrl, AppConfig.supabaseKey);

  static const Duration timeout = Duration(seconds: 12);

  User? get user => client.auth.currentUser;
  String get email => user?.email ?? '';
  bool get signedIn => client.auth.currentSession != null;

  Future<void> signIn(String email, String password) async {
    await client.auth
        .signInWithPassword(email: email.trim(), password: password)
        .timeout(timeout);
  }

  Future<void> signOut() async {
    await client.auth.signOut();
  }

  List<Map<String, dynamic>> _rows(dynamic data) {
    if (data is List) {
      return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    return const [];
  }

  Future<Map<String, Broadcast>> broadcasts() async {
    final rows = await _reader.from('broadcasts').select('slug,channel,url').timeout(timeout);
    final out = <String, Broadcast>{};
    for (final r in _rows(rows)) {
      final b = Broadcast.fromRow(r);
      if (b.slug.isNotEmpty) out[b.slug] = b;
    }
    return out;
  }

  /// تحديث أو إضافة رابط مباراة، من غير ما نفترض شكل المفتاح الأساسي.
  Future<void> setBroadcast(String slug, String channel, String url) async {
    final payload = {
      'slug': slug,
      'channel': channel,
      'url': url,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    final updated = await client
        .from('broadcasts')
        .update({'channel': channel, 'url': url, 'updated_at': payload['updated_at']})
        .eq('slug', slug)
        .select('slug')
        .timeout(timeout);
    if (_rows(updated).isEmpty) {
      await client.from('broadcasts').insert(payload).timeout(timeout);
    }
  }

  Future<void> clearBroadcast(String slug) async {
    await client.from('broadcasts').delete().eq('slug', slug).timeout(timeout);
  }

  /// مكتبة القنوات على السيرفر (channel + url + قاعدة الدوري/الوقت).
  Future<List<Map<String, dynamic>>> libraryRows() async {
    final rows = await _reader
        .from('library')
        .select('id,channel,url,league,from_time,to_time')
        .order('channel')
        .timeout(timeout);
    return _rows(rows);
  }

  Future<void> addLibraryChannel({
    required String channel,
    required String url,
    String league = '',
    String from = '',
    String to = '',
  }) async {
    await client.from('library').insert({
      'channel': channel.trim(),
      'url': url.trim(),
      'league': league.trim().isEmpty ? null : league.trim(),
      'from_time': from.trim().isEmpty ? null : from.trim(),
      'to_time': to.trim().isEmpty ? null : to.trim(),
    }).timeout(timeout);
  }

  Future<void> deleteLibraryChannel(String id) async {
    await client.from('library').delete().eq('id', id).timeout(timeout);
  }

  Future<List<Map<String, dynamic>>> newsRows() async {
    final rows = await client
        .from('news')
        .select('id,title,body,source,hidden,created_at')
        .order('created_at', ascending: false)
        .timeout(timeout);
    return _rows(rows);
  }

  Future<void> addNews(String title, String body) async {
    await client.from('news').insert({
      'title': title,
      'body': body,
      'source': 'manual',
      'hidden': false,
    }).timeout(timeout);
  }

  Future<void> setNewsHidden(String id, bool hidden) async {
    await client.from('news').update({'hidden': hidden}).eq('id', id).timeout(timeout);
  }

  Future<void> deleteNews(String id) async {
    await client.from('news').delete().eq('id', id).timeout(timeout);
  }

  Future<Set<String>> hiddenKeys() async {
    final rows = await client.from('news_hidden').select('key,hidden').timeout(timeout);
    return _rows(rows)
        .where((r) => r['hidden'] == true)
        .map((r) => '${r['key'] ?? ''}')
        .where((k) => k.isNotEmpty)
        .toSet();
  }

  Future<void> setGeneratedHidden(String key, bool hidden) async {
    final existing = await client
        .from('news_hidden')
        .update({'hidden': hidden})
        .eq('key', key)
        .select('key')
        .timeout(timeout);
    if (_rows(existing).isEmpty) {
      await client.from('news_hidden').insert({'key': key, 'hidden': hidden}).timeout(timeout);
    }
  }

  Future<SiteSettings> settings() async {
    final rows = await client
        .from('settings')
        .select('site_name,tagline,contact_line,live_enabled')
        .eq('id', 'site')
        .timeout(timeout);
    final list = _rows(rows);
    return list.isEmpty ? SiteSettings() : SiteSettings.fromRow(list.first);
  }

  Future<void> saveSettings({
    required String siteName,
    required String tagline,
    required String contactLine,
    required bool liveEnabled,
  }) async {
    final payload = {
      'site_name': siteName,
      'tagline': tagline,
      'contact_line': contactLine,
      'live_enabled': liveEnabled,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    final updated = await client
        .from('settings')
        .update(payload)
        .eq('id', 'site')
        .select('id')
        .timeout(timeout);
    if (_rows(updated).isEmpty) {
      await client.from('settings').insert({'id': 'site', ...payload}).timeout(timeout);
    }
  }
}
