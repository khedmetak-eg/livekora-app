import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// كاش محلي على الجهاز: آخر نسخة من بيانات الموقع، وقواعد مكتبة الروابط
/// في تطبيق الأدمن. القراءة من هنا فورية، عشان الشاشة ما تستناش النت.
class LocalStore {
  static const String _dataKey = 'livekora.data.v1';
  static const String _dataAtKey = 'livekora.data.at.v1';
  static const String _rulesKey = 'livekora.rules.v1';
  static const String _themeKey = 'livekora.theme.v1';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<Map<String, dynamic>?> readData() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_dataKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  Future<DateTime?> readDataAt() async {
    final prefs = await _prefs;
    final v = prefs.getString(_dataAtKey);
    return v == null ? null : DateTime.tryParse(v);
  }

  Future<void> writeData(Map<String, dynamic> json) async {
    final prefs = await _prefs;
    await prefs.setString(_dataKey, jsonEncode(json));
    await prefs.setString(_dataAtKey, DateTime.now().toUtc().toIso8601String());
  }

  Future<List<Map<String, dynamic>>> readRules() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_rulesKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> writeRules(List<Map<String, dynamic>> rules) async {
    final prefs = await _prefs;
    await prefs.setString(_rulesKey, jsonEncode(rules));
  }

  Future<String?> readTheme() async => (await _prefs).getString(_themeKey);

  Future<void> writeTheme(String value) async => (await _prefs).setString(_themeKey, value);
}
