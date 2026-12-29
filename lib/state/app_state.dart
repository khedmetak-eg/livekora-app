import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../core/format.dart';
import '../core/models.dart';
import '../core/remote.dart';
import '../core/store.dart';

/// حالة تطبيق المستخدم: بيانات الموقع + روابط المشاهدة + الأخبار المكتوبة.
///
/// ترتيب القراءة: الكاش على الجهاز فوراً، وبعده النسخة المدمجة في التطبيق،
/// وبعدين الشبكة في الخلفية. الشاشة عمرها ما تستنى الشبكة عشان ترسم.
class AppState extends ChangeNotifier {
  AppState({required this.remote, required this.store});

  final Remote remote;
  final LocalStore store;

  AppData? data;
  Map<String, Broadcast> broadcasts = const {};
  List<NewsItem> manualNews = const [];
  Set<String> hiddenKeys = const {};
  SiteSettings settings = SiteSettings();

  bool loading = true;
  bool refreshing = false;
  String? error;
  DateTime? dataAt;

  /// آخر نسخة من الملف المبني، عشان كل تحديث للحالة الحية يتركب عليها من غير
  /// ما نعيد تنزيل نص ميجا كل شوية.
  AppData? _base;
  Map<String, LiveState> _live = const {};

  Timer? _timer;
  Timer? _liveTimer;

  Future<void> init() async {
    final cached = await store.readData();
    if (cached != null) {
      // النسخة المحفوظة بتتعرض للقراءة السريعة بس، ومش بنثق في حالتها
      // ونتيجتها: لو عمرها أكتر من عشر دقايق مش بنعرضها خالص، عشان مباراة
      // خلصت أو بدأت ما تفضلش شايلة الحالة القديمة على الشاشة.
      final at = await store.readDataAt();
      final age = at == null ? null : DateTime.now().toUtc().difference(at);
      final freshEnough = age != null && age.inMinutes < 10;
      if (freshEnough) {
        _base = AppData.fromJson(cached);
        data = _base;
        dataAt = at;
        loading = false;
        notifyListeners();
      }
    }
    if (data == null) {
      await _loadBundled();
    }
    unawaited(refresh());
    _timer ??= Timer.periodic(const Duration(minutes: 5), (_) => refresh());
    // الحالة الحية بتتقرا كل 30 ثانية طول ما التطبيق في المقدمة، وبرضه عند
    // الرجوع ليه، عشان مباراة تبدأ وهو فاتح تتقلب مباشر من غير ما يستنى.
    _liveTimer ??= Timer.periodic(const Duration(seconds: 30), (_) => refreshLive());
  }

  Future<void> _loadBundled() async {
    try {
      final raw = await rootBundle.loadString('assets/data.json');
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        _base = AppData.fromJson(decoded);
        data = _base;
        loading = false;
        notifyListeners();
      }
    } catch (_) {
      // مفيش نسخة مدمجة؟ نكمل، والشاشة هتقول إن مفيش بيانات.
    }
  }

  Future<void> refresh() async {
    if (refreshing) return;
    refreshing = true;
    notifyListeners();
    try {
      final raw = await remote.fetchDataRaw();
      final parsed = AppData.fromJson(raw);
      final changed = _base == null || _base!.generatedAt != parsed.generatedAt;
      _base = parsed;
      data = parsed.mergeLive(_live);
      dataAt = DateTime.now().toUtc();
      error = null;
      // الملف بقى فيه خريطة الموسم كله (نص ميجا تقريباً)، فمش بنكتبه على
      // الجهاز غير لما البيانات نفسها تتغير.
      if (changed) await store.writeData(raw);
    } catch (e) {
      error = _readable(e);
    }
    await _refreshSupabase();
    refreshing = false;
    loading = false;
    notifyListeners();
  }

  /// تحديث خفيف: الحالة والنتيجة بس، من غير ما نعيد تنزيل الملف الكبير.
  Future<void> refreshLive() async {
    if (refreshing) return;
    try {
      final live = await remote.fetchLive();
      _live = live;
      final base = _base;
      if (base != null) {
        data = base.mergeLive(live);
        notifyListeners();
      }
    } catch (_) {
      // شبكة قطعت؟ بنسيب اللي عندنا زي ما هو.
    }
  }

  Future<void> _refreshSupabase() async {
    try {
      broadcasts = await remote.broadcasts();
    } catch (_) {}
    try {
      settings = await remote.settings();
    } catch (_) {}
    try {
      manualNews = await remote.manualNews();
    } catch (_) {}
    try {
      hiddenKeys = await remote.hiddenNewsKeys();
    } catch (_) {}
  }

  Broadcast? broadcastFor(String slug) => broadcasts[slug];

  /// اسم القناة اللي المباراة هتتذاع عليها، أو null لو لسه مفيش تعيين.
  String? channelFor(String slug) {
    final channel = broadcasts[slug]?.channel.trim() ?? '';
    return channel.isEmpty ? null : channel;
  }

  /// الأخبار المعروضة: المكتوبة من الأدمن + المولّدة، بدون المخفي.
  List<NewsItem> get visibleNews {
    final items = <NewsItem>[];
    for (final n in manualNews) {
      if (!n.hidden) items.add(n);
    }
    for (final n in data?.news ?? const <NewsItem>[]) {
      if (hiddenKeys.contains(hashKey(n.title))) continue;
      items.add(n);
    }
    return items;
  }

  MatchItem? match(String slug) => data?.matchBySlug(slug);

  List<MatchItem> get todayMatches => data?.today ?? const <MatchItem>[];

  /// تاريخ القاهرة النهاردة (مش تاريخ الجهاز) — التنقل بين الأيام بيبدأ منه.
  String get todayIso => cairoTodayIso();

  /// مباريات يوم معين من البيانات المحمّلة على الجهاز، من غير أي طلب نت.
  List<MatchItem> matchesOn(String iso) => data?.matchesOn(iso) ?? const <MatchItem>[];

  String get coverageFrom => data?.coverageFrom ?? '';

  String get coverageTo => data?.coverageTo ?? '';

  String get dataAge => freshness(dataAt?.toIso8601String() ?? data?.generatedAt);

  String _readable(Object e) {
    final t = e.toString().toLowerCase();
    if (t.contains('timeout') ||
        t.contains('socket') ||
        t.contains('failed host') ||
        t.contains('clientexception') ||
        t.contains('failed to fetch') ||
        t.contains('xmlhttprequest')) {
      return 'مفيش اتصال بالنت دلوقتي — بتشوف نسخة محفوظة على الجهاز.';
    }
    return 'مش قادر أجيب آخر البيانات دلوقتي — بتشوف نسخة محفوظة على الجهاز.';
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
