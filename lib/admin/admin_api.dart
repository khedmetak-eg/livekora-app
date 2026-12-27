import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config.dart';
import '../core/models.dart';

/// كل النداءات اللي أدمن التطبيق بيعملها. القراءة عامة، والكتابة مسموحة
/// لحساب المالك بس (RLS على السيرفر، مش على التطبيق).
class AdminApi {
  AdminApi(this.client);

  final SupabaseClient client;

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

  /// القراءة هنا بالمفتاح العام بس (زي الزائر): جدول الروابط بيسمح بالقراءة
  /// للزائر، والكتابة بس لحساب المالك. الجلسة بتتستخدم في الكتابة لوحدها.
  Future<Map<String, Broadcast>> broadcasts() async {
    final uri = Uri.parse(
      '${AppConfig.supabaseUrl}/rest/v1/broadcasts?select=slug,channel,url',
    );
    final res = await http.get(uri, headers: {
      'apikey': AppConfig.supabaseKey,
      'Accept': 'application/json',
    }).timeout(timeout);
    final out = <String, Broadcast>{};
    if (res.statusCode != 200) return out;
    final decoded = jsonDecode(utf8.decode(res.bodyBytes));
    for (final r in _rows(decoded)) {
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
