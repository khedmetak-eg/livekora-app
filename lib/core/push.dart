import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// نوع إشعار: مفتاح في الإعدادات وتوبيك في فايربيز.
///
/// كل نوع ليه توبيك لوحده (team_<slug>_<suffix>) عشان المفتاح يشتغل لوحده
/// من غير بناء نسخة جديدة. اللي الناس عايزاه مفتوح من أول ما تختار الفريق،
/// والزحمة (الصفرا والتبديلات) مقفولة.
class PushCategory {
  const PushCategory(this.key, this.label, this.suffix, {this.on = true});

  final String key;
  final String label;
  final String suffix;
  final bool on;
}

/// إشعارات المباريات.
///
/// المستخدم بيختار فريقه (أو تلاتة بحد أقصى)، وكل فريق ليه توبيك لكل نوع
/// إشعار. مفيش حساب ولا تسجيل دخول: التوبيك هو الاشتراك، وفايربيز شايله.
class PushService {
  PushService._();

  static final PushService instance = PushService._();

  static const _kTeams = 'push_teams';
  static const _kCats = 'push_cats';
  static const _kAsked = 'push_asked';
  static const _kEnabled = 'push_enabled';

  /// أقصى عدد فرق يتابعها جهاز واحد.
  static const int maxTeams = 3;

  /// الأنواع بترتيب عرضها في الإعدادات.
  static const List<PushCategory> categories = <PushCategory>[
    PushCategory('goal', 'الأهداف', 'goal'),
    PushCategory('pen', 'ركلة الجزاء', 'pen'),
    PushCategory('og', 'هدف في مرماه', 'og'),
    PushCategory('red', 'البطاقات الحمرا', 'red'),
    PushCategory('ht', 'نهاية الشوط الأول', 'ht'),
    PushCategory('2h', 'بداية الشوط الثاني', '2h'),
    PushCategory('ft', 'نهاية المباراة', 'ft'),
    PushCategory('yc', 'البطاقات الصفرا', 'yc', on: false),
    PushCategory('sub', 'التبديلات', 'sub', on: false),
  ];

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

  Future<List<String>> teams() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_kTeams) ?? const <String>[];
  }

  /// الأنواع المفتوحة. أول مرة = الافتراضي (الصفرا والتبديلات مقفولة).
  Future<Set<String>> cats() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(_kCats);
    if (stored == null) {
      return categories.where((c) => c.on).map((c) => c.key).toSet();
    }
    return stored.toSet();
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
    await _sync(before, after, await cats());
  }

  /// مفتاح نوع واحد: بيشترك أو يفك توبيك النوع ده لكل فرق المستخدم.
  Future<void> setCat(String key, bool on) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await cats();
    if (on) {
      current.add(key);
    } else {
      current.remove(key);
    }
    await prefs.setStringList(_kCats, current.toList());
    final teams = prefs.getStringList(_kTeams) ?? const <String>[];
    await _sync(teams, teams, current);
  }

  Future<void> _sync(List<String> before, List<String> after, Set<String> cats) async {
    if (!_ready) return;
    final messaging = FirebaseMessaging.instance;
    for (final slug in before) {
      if (!after.contains(slug)) {
        for (final c in categories) {
          await _safe(() => messaging.unsubscribeFromTopic('team_${slug}_${c.suffix}'));
        }
      }
    }
    for (final slug in after) {
      for (final c in categories) {
        if (cats.contains(c.key)) {
          await _safe(() => messaging.subscribeToTopic('team_${slug}_${c.suffix}'));
        } else {
          await _safe(() => messaging.unsubscribeFromTopic('team_${slug}_${c.suffix}'));
        }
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
