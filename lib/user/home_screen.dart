import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_scope.dart';
import '../core/brand.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/day_bar.dart';
import 'leagues_screen.dart';
import 'match_screen.dart';
import 'news_screen.dart';

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _tab = 0;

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
              const Padding(
                padding: EdgeInsets.only(top: 20),
                child: EmptyCard(text: 'مفيش بيانات على الجهاز لسه. اتأكد من النت واضغط تحديث.'),
              ),
            if (data != null) ...[
              if (isToday && state.settings.liveEnabled && data.live.isNotEmpty)
                _liveSection(context, state, data.live),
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
                  'المصدر: ${data.source}\nالموسم ${data.season} · التطبيق نسخة ${state.dataAge}',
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
        watchUrl: state.watchUrlFor(m.slug),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => MatchScreen(slug: m.slug, fallback: m)),
        ),
      ),
    );
  }

  Widget _liveSection(BuildContext context, AppState state, List<LiveRow> rows) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHead(title: 'بث مباشر', note: 'روابط رسمية فقط — مفيش مشغّل فيديو'),
        for (final row in rows.take(4))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(row.league, style: Brand.t(11.5, weight: FontWeight.w600, color: Brand.muted)),
                          const SizedBox(height: 3),
                          Text(row.teams, style: Brand.t(14, weight: FontWeight.w700)),
                          const SizedBox(height: 3),
                          Text('${arDate(row.date)} · ${arTime(row.time)}', style: Brand.t(11.5, color: Brand.muted)),
                        ],
                      ),
                    ),
                    _watchButton(context, state, row.slug, row.watch),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _watchButton(BuildContext context, AppState state, String slug, String fallbackLabel) {
    final channel = state.channelFor(slug);
    final url = state.watchUrlFor(slug);
    final label = channel == null ? fallbackLabel : 'شاهد على $channel';
    if (url == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: Brand.amber.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text('سيتم الإعلان', style: Brand.t(11, weight: FontWeight.w700, color: Brand.amber)),
      );
    }
    return FilledButton.tonal(
      onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
      style: FilledButton.styleFrom(minimumSize: const Size(0, 38), padding: const EdgeInsets.symmetric(horizontal: 12)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.open_in_new, size: 14),
          const SizedBox(width: 5),
          Text(label, style: Brand.t(12, weight: FontWeight.w700)),
        ],
      ),
    );
  }
}
