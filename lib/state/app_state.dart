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
  Map<String, String> library = const {};
  SiteSettings settings = SiteSettings();

  bool loading = true;
  bool refreshing = false;
  String? error;
  DateTime? dataAt;

  Timer? _timer;

  Future<void> init() async {
    final cached = await store.readData();
    if (cached != null) {
      data = AppData.fromJson(cached);
      dataAt = await store.readDataAt();
      loading = false;
      notifyListeners();
    }
    if (data == null) {
      await _loadBundled();
    }
    unawaited(refresh());
    _timer ??= Timer.periodic(const Duration(minutes: 5), (_) => refresh());
  }

  Future<void> _loadBundled() async {
    try {
      final raw = await rootBundle.loadString('assets/data.json');
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        data = AppData.fromJson(decoded);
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
      final changed = data == null || data!.generatedAt != parsed.generatedAt;
      data = parsed;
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
    try {
      library = await remote.library();
    } catch (_) {}
  }

  Broadcast? broadcastFor(String slug) => broadcasts[slug];

  /// اسم القناة اللي المباراة هتتذاع عليها، أو null لو لسه مفيش تعيين.
  String? channelFor(String slug) {
    final channel = broadcasts[slug]?.channel.trim() ?? '';
    return channel.isEmpty ? null : channel;
  }

  /// رابط المشاهدة: رابط المباراة نفسه لو موجود، وإلا من مكتبة القنوات بالاسم.
  String? watchUrlFor(String slug) {
    final b = broadcasts[slug];
    if (b == null) return null;
    final direct = safeUrl(b.url);
    if (direct != null) return direct;
    final key = b.channel.trim().toLowerCase();
    if (key.isEmpty) return null;
    return safeUrl(library[key] ?? '');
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
