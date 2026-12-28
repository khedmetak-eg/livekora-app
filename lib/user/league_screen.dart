import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/brand.dart';
import '../core/models.dart';
import '../widgets/common.dart';
import 'match_screen.dart';

class LeagueScreen extends StatelessWidget {
  const LeagueScreen({super.key, required this.slug, this.fallback});

  final String slug;
  final LeagueData? fallback;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    LeagueData? league = fallback;
    for (final l in state.data?.leagues ?? const <LeagueData>[]) {
      if (l.slug == slug) league = l;
    }

    if (league == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('مفيش بيانات للدوري ده.')));
    }

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(league.name, style: Brand.t(17, weight: FontWeight.w800)),
          bottom: const TabBar(
            tabs: [Tab(text: 'الجدول'), Tab(text: 'قادمة'), Tab(text: 'نتائج')],
          ),
        ),
        body: TabBarView(
          children: [
            _TableView(rows: league.table),
            _MatchesView(matches: league.upcoming),
            _MatchesView(matches: league.results),
          ],
        ),
      ),
    );
  }
}

class _TableView extends StatelessWidget {
  const _TableView({required this.rows});

  final List<StandingRow> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const Center(child: Text('مفيش جدول.'));
    final muted = Theme.of(context).colorScheme.onSurface.withOpacity(0.7);
    return ListView(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 24),
      children: [
        Padding(
          // نفس المسافة الجوّانية بتاعة صف الفريق (10 + حد الكارت 1) عشان
          // أعمدة العنوان تطلع فوق أعمدة الأرقام بالظبط.
          padding: const EdgeInsets.fromLTRB(11, 8, 11, 8),
          child: Row(
            children: [
              SizedBox(width: 26, child: Text('#', style: Brand.t(12, weight: FontWeight.w600, color: muted))),
              Expanded(child: Text('الفريق', style: Brand.t(12, weight: FontWeight.w600, color: muted))),
              SizedBox(width: 30, child: Text('لعب', textAlign: TextAlign.center, style: Brand.t(12, weight: FontWeight.w600, color: muted))),
              SizedBox(width: 40, child: Text('فارق', textAlign: TextAlign.center, style: Brand.t(12, weight: FontWeight.w600, color: muted))),
              SizedBox(width: 34, child: Text('نقاط', textAlign: TextAlign.center, style: Brand.t(12, weight: FontWeight.w600, color: muted))),
            ],
          ),
        ),
        for (final r in rows)
          Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Theme.of(context).dividerTheme.color ?? Brand.line),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 26,
                  child: Text('${r.pos}', style: Brand.t(12, weight: FontWeight.w700, color: _zoneColor(r.zone))),
                ),
                Expanded(
                  child: Row(
                    children: [
                      Crest(url: r.crest, name: r.team, size: 24),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(r.team, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: Brand.t(13.5, weight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 30, child: Text('${r.played}', textAlign: TextAlign.center, style: Brand.t(12.5))),
                SizedBox(
                  width: 40,
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(r.gd, textAlign: TextAlign.center, style: Brand.t(12.5)),
                  ),
                ),
                SizedBox(
                  width: 34,
                  child: Text('${r.pts}', textAlign: TextAlign.center,
                      style: Brand.t(13, weight: FontWeight.w800)),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Color _zoneColor(String zone) {
    switch (zone) {
      case 'ucl':
        return Brand.green;
      case 'uel':
        return const Color(0xFF2F7FBF);
      case 'conf':
        return const Color(0xFF7A5CD6);
      case 'rel':
        return Brand.live;
      default:
        return Brand.muted;
    }
  }
}

class _MatchesView extends StatelessWidget {
  const _MatchesView({required this.matches});

  final List<MatchItem> matches;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (matches.isEmpty) {
      return const Center(child: Text('مفيش مباريات في القسم ده.'));
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
      children: [
        for (final m in matches)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: MatchCard(
              match: m,
              watchChannel: state.channelFor(m.slug),
                    onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => MatchScreen(slug: m.slug, fallback: m)),
              ),
            ),
          ),
      ],
    );
  }
}
