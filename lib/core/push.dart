import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// إشعارات المباريات.
///
/// المستخدم بيختار فريقه (أو تلاتة بحد أقصى)، وكل فريق ليه توبيك عند فايربيز:
/// team_<slug> للأهداف والبطاقات الحمرا، وteam_<slug>_yc للصفرا لوحده ومقفولة
/// افتراضيًا. مفيش حساب ولا تسجيل دخول: التوبيك هو الاشتراك، وفايربيز شايله.
class PushService {
  PushService._();

  static final PushService instance = PushService._();

  static const _kTeams = 'push_teams';
  static const _kYellow = 'push_yellow';
  static const _kAsked = 'push_asked';
  static const _kEnabled = 'push_enabled';

  /// أقصى عدد فرق يتابعها جهاز واحد.
  static const int maxTeams = 3;

  bool _ready = false;

  /// فايربيز اشتغل ولا لأ. نسخة الإدارة من غير google-services، فبتبقى false
  /// والتطبيق بيكمل عادي من غير إشعارات.
  bool get ready => _ready;

  Future<void> init() async {
    if (kIsWeb) return;
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await Firebase.initializeApp();
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  Future<bool> askedBefore() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kAsked) ?? false;
  }

  Future<bool> enabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kEnabled) ?? false;
  }

  Future<bool> yellowOn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kYellow) ?? false;
  }

  Future<List<String>> teams() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_kTeams) ?? const <String>[];
  }

  /// إذن الإشعارات بيتطلب مرة واحدة. لو رفض، بنسجّل إننا سألنا ومش بنرجع نسأل
  /// كل مرة يفتح فيها التطبيق.
  Future<bool> askPermission() async {
    final prefs = await SharedPreferences.getInstance();
    if (!_ready) {
      await prefs.setBool(_kAsked, true);
      await prefs.setBool(_kEnabled, false);
      return false;
    }
    try {
      final settings = await FirebaseMessaging.instance.requestPermission();
      final status = settings.authorizationStatus;
      final ok = status == AuthorizationStatus.authorized || status == AuthorizationStatus.provisional;
      await prefs.setBool(_kAsked, true);
      await prefs.setBool(_kEnabled, ok);
      return ok;
    } catch (_) {
      await prefs.setBool(_kAsked, true);
      await prefs.setBool(_kEnabled, false);
      return false;
    }
  }

  /// بيحفظ الفرق ويظبط الاشتراك في التوبيكات: بيشترك في الجديد ويفك القديم.
  Future<void> saveTeams(List<String> slugs) async {
    final prefs = await SharedPreferences.getInstance();
    final before = prefs.getStringList(_kTeams) ?? const <String>[];
    final after = slugs.take(maxTeams).toList();
    await prefs.setStringList(_kTeams, after);
    final yellow = prefs.getBool(_kYellow) ?? false;
    await _sync(before, after, yellow);
  }

  /// مفتاح البطاقات الصفرا: توبيك منفصل، فلو مقفول مفيش إشعار بيتبعت أصلًا.
  Future<void> setYellow(bool on, List<String> slugs) async {
    final prefs = await SharedPreferences.getInstance();
    final before = prefs.getStringList(_kTeams) ?? const <String>[];
    await prefs.setBool(_kYellow, on);
    await _sync(before, before, on);
  }

  Future<void> _sync(List<String> before, List<String> after, bool yellow) async {
    if (!_ready) return;
    final messaging = FirebaseMessaging.instance;
    for (final slug in before) {
      if (!after.contains(slug)) {
        await _safe(() => messaging.unsubscribeFromTopic('team_$slug'));
        await _safe(() => messaging.unsubscribeFromTopic('team_${slug}_yc'));
      }
    }
    for (final slug in after) {
      await _safe(() => messaging.subscribeToTopic('team_$slug'));
      if (yellow) {
        await _safe(() => messaging.subscribeToTopic('team_${slug}_yc'));
      } else {
        await _safe(() => messaging.unsubscribeFromTopic('team_${slug}_yc'));
      }
    }
  }

  Future<void> _safe(Future<void> Function() call) async {
    try {
      await call();
    } catch (_) {
      // التوبيك مش بيوقف التطبيق لو الشبكة قطعت.
    }
  }
}
