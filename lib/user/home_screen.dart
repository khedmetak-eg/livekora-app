import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../app_scope.dart';
import '../core/brand.dart';
import '../core/config.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/push.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/day_bar.dart';
import 'leagues_screen.dart';
import 'match_screen.dart';
import 'news_screen.dart';
import 'notifications_screen.dart';

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    // أول فتح: إذن الإشعارات مرة واحدة، وبعده اختيار الفريق. لو رفض الإذن
    // مش بنسأل تاني ولا بنزن عليه في كل فتحة.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // الإشعارات على أندرويد بس، فمش بنعرض الشاشة على الويب أصلًا.
      if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
      final push = PushService.instance;
      if (await push.askedBefore()) return;
      await push.askPermission();
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const NotificationsScreen(firstRun: true)),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[const HomeTab(), const LeaguesScreen(), const NewsScreen()];
    return Scaffold(
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.sports_soccer_outlined), selectedIcon: Icon(Icons.sports_soccer), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.table_chart_outlined), selectedIcon: Icon(Icons.table_chart), label: 'الدوريات'),
          NavigationDestination(icon: Icon(Icons.article_outlined), selectedIcon: Icon(Icons.article), label: 'أخبار'),
        ],
      ),
    );
  }
}

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  /// اليوم اللي المستخدم واقف عليه. null = النهاردة (بتوقيت القاهرة).
  String? _day;

  String _selected(String todayIso) => _day ?? todayIso;

  void _shift(int delta, AppData data) {
    final next = shiftIsoDay(_selected(cairoTodayIso()), delta);
    if (data.coverageFrom.isNotEmpty && next.compareTo(data.coverageFrom) < 0) return;
    if (data.coverageTo.isNotEmpty && next.compareTo(data.coverageTo) > 0) return;
    setState(() => _day = next);
  }

  void _pick(String iso) => setState(() => _day = iso);

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final data = state.data;
    final todayIso = cairoTodayIso();
    final day = _selected(todayIso);
    final isToday = day == todayIso;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.sports_soccer, size: 22, color: Brand.green),
            const SizedBox(width: 8),
            Text(state.settings.siteName),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'الإشعارات',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            ),
            icon: const Icon(Icons.notifications_none),
          ),
          IconButton(
            tooltip: 'تحديث',
            onPressed: state.refreshing ? null : state.refresh,
            icon: state.refreshing
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: state.refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
          children: [
            FreshnessBar(text: state.dataAge, error: state.error, busy: state.refreshing),
            if (state.settings.tagline.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(state.settings.tagline, style: Brand.t(13, color: Brand.muted)),
              ),
            if (data == null && state.loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 60),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (data == null && !state.loading)
              Padding(
                padding: const EdgeInsets.only(top: 20),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'مفيش بيانات على الجهاز لسه. اتأكد من النت واضغط تحديث.',
                          style: Brand.t(13.5, color: Brand.ink2, height: 1.7),
                        ),
                        const SizedBox(height: 6),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton.icon(
                            onPressed: state.refreshing ? null : state.refresh,
                            icon: state.refreshing
                                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                                : const Icon(Icons.refresh, size: 18),
                            label: Text(state.refreshing ? 'بيحدّث…' : 'حدّث البيانات'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            if (data != null) ...[
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: DayBar(
                  day: day,
                  todayIso: todayIso,
                  coverageFrom: data.coverageFrom,
                  coverageTo: data.coverageTo,
                  onShift: (delta) => _shift(delta, data),
                  onPick: _pick,
                ),
              ),
              // مباراة بدأت قبل نص الليل ولسه شغالة بتفضل تحت يومها، فبنطلعها
              // هنا فوق أي قائمة عشان متختفيش لمجرد إن التاريخ اتقلب.
              if (data.live.isNotEmpty) ...[
                SectionHead(title: 'مباشر الآن', note: _countLabel(data.live.length)),
                for (final row in data.live)
                  if (_matchBySlug(data, row.slug) != null)
                    _matchCard(context, state, _matchBySlug(data, row.slug)!),
                const SizedBox(height: 6),
              ],
              SectionHead(
                title: isToday ? 'مباريات اليوم' : 'مباريات ${arDayMonth(day)}',
                note: _countLabel(data.matchesOn(day).length),
              ),
              ..._dayBody(context, state, data, day, isToday),
              if (!isToday)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Center(
                    child: TextButton.icon(
                      onPressed: () => _pick(todayIso),
                      icon: const Icon(Icons.today, size: 18),
                      label: const Text('ارجع لمباريات النهاردة'),
                    ),
                  ),
                ),
              if (isToday) ...[
                SectionHead(title: 'آخر النتائج'),
                if (data.recent.isEmpty)
                  const EmptyCard(text: 'لسه مفيش نتائج.')
                else
                  for (final m in data.recent.take(12)) _matchCard(context, state, m),
              ],
              const SizedBox(height: 18),
              Center(
                child: Text(
                  'الموسم ${data.season} · التطبيق نسخة ${AppConfig.appVersion}',
                  textAlign: TextAlign.center,
                  style: Brand.t(11, color: Brand.muted),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// جسم اليوم: المباريات، أو رسالة عربية واضحة لو اليوم فاضي أو مش عندنا فيه بيانات.
  /// بيدور على المباراة في أي يوم، مش في يوم واحد بس.
  MatchItem? _matchBySlug(AppData data, String slug) {
    for (final list in [data.today, data.yesterday, data.tomorrow, data.recent, ...data.days.values]) {
      for (final m in list) {
        if (m.slug == slug) return m;
      }
    }
    return null;
  }

  List<Widget> _dayBody(BuildContext context, AppState state, AppData data, String day, bool isToday) {
    final matches = data.matchesOn(day);
    if (!data.coversDay(day)) {
      final from = data.coverageFrom.isEmpty ? '' : arFullDate(data.coverageFrom);
      final to = data.coverageTo.isEmpty ? '' : arFullDate(data.coverageTo);
      return [
        EmptyCard(
          text: from.isEmpty
              ? 'مفيش بيانات عندنا لليوم ده.'
              : 'مفيش بيانات عندنا لليوم ده. بنغطي من $from لـ $to.',
        ),
      ];
    }
    if (matches.isEmpty) {
      return [
        EmptyCard(
          text: isToday
              ? 'مفيش مباريات في الدوريات اللي بنغطيها النهاردة.'
              : 'مفيش مباريات في الدوريات اللي بنغطيها يوم ${arDayMonth(day)}. السهمين فوق بيودوك لأي يوم تاني.',
        ),
      ];
    }
    return [for (final m in matches) _matchCard(context, state, m, showDay: false)];
  }

  String _countLabel(int count) {
    if (count == 0) return '';
    if (count == 1) return 'مباراة واحدة';
    if (count == 2) return 'مباراتين';
    if (count <= 10) return '$count مباريات';
    return '$count مباراة';
  }

  Widget _matchCard(BuildContext context, AppState state, MatchItem m, {bool showDay = true}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: MatchCard(
        match: m,
        showDay: showDay,
        watchChannel: state.channelFor(m.slug),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => MatchScreen(slug: m.slug, fallback: m)),
        ),
      ),
    );
  }
}
