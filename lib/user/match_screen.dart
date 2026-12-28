import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/brand.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../widgets/common.dart';
import '../widgets/pitch.dart';

class MatchScreen extends StatelessWidget {
  const MatchScreen({super.key, required this.slug, this.fallback});

  final String slug;
  final MatchItem? fallback;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final match = state.match(slug) ?? fallback;
    if (match == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('المباراة مش موجودة.')));
    }
    final channel = state.channelFor(slug);
    final lineup = state.data?.lineupFor(slug);

    return Scaffold(
      appBar: AppBar(title: Text(match.league, style: Brand.t(15, weight: FontWeight.w700))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
              child: Column(
                children: [
                  Text(
                    '${arDate(match.date)} · ${match.played ? 'انتهت' : arTime(match.time)}',
                    style: Brand.t(12, color: Brand.muted),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _team(match.homeAr, match.homeCrest, match.played ? '${match.hg}' : null),
                      ),
                      if (!match.played)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            arTime(match.time),
                            style: Brand.t(22, weight: FontWeight.w800),
                          ),
                        )
                      else
                        const SizedBox(width: 8),
                      Expanded(
                        child: _team(match.awayAr, match.awayCrest, match.played ? '${match.ag}' : null),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.tv_outlined, size: 18, color: Brand.green),
                      const SizedBox(width: 6),
                      Text('القناة الناقلة', style: Brand.t(14, weight: FontWeight.w800)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    channel ??
                        (match.played
                            ? 'مش متسجلة عندنا.'
                            : 'لسه متحددتش. أول ما تتحدد هتظهر هنا.'),
                    style: Brand.t(15, weight: FontWeight.w800, height: 1.6),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'القناة معلومة بس. التطبيق مابيعرضش ولا بيوصّل لأي بث.',
                    style: Brand.t(11, color: Brand.muted, height: 1.6),
                  ),
                ],
              ),
            ),
          ),
          if (match.referee.isNotEmpty || match.round.isNotEmpty || match.venue.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.info_outline, size: 18, color: Brand.green),
                        const SizedBox(width: 6),
                        Text('بيانات المباراة', style: Brand.t(14, weight: FontWeight.w800)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (match.referee.isNotEmpty) _infoRow('الحكم', match.referee),
                    if (match.round.isNotEmpty) _infoRow('الجولة', match.round),
                    if (match.venue.isNotEmpty) _infoRow('الملعب', match.venue),
                  ],
                ),
              ),
            ),
          ],
          if (lineup != null) ...[
            const SizedBox(height: 12),
            _lineupCard(lineup, match),
          ],
          if (match.summary.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('عن المباراة', style: Brand.t(14, weight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Text(match.summary, style: Brand.t(13.5, color: Brand.ink2, height: 1.9)),
                    if (match.stats.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(match.stats, style: Brand.t(12.5, color: Brand.muted, height: 1.8)),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// التشكيل: الفريقين، الخطة، المدرب، الأساسيين بالقميص، والبدلاء.
  ///
  /// الأساسيين بيتارسموا على ملعب لما تبقى الإحداثيات موجودة لكل واحد فيهم؛
  /// لو ناقصة، بنرجع للقايمة زي الأول بدل ما نرسم ملعب غلط.
  Widget _lineupCard(Lineup lineup, MatchItem match) {
    final homeSpots = spotsFor(lineup.home);
    final awaySpots = spotsFor(lineup.away);
    final onPitch = homeSpots.isNotEmpty && awaySpots.isNotEmpty;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.groups_outlined, size: 18, color: Brand.green),
                const SizedBox(width: 6),
                Text('التشكيل', style: Brand.t(14, weight: FontWeight.w800)),
              ],
            ),
            if (onPitch) ...[
              const SizedBox(height: 10),
              Text(match.awayAr, style: Brand.t(12, weight: FontWeight.w700, color: Brand.muted)),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: PitchLineup(home: homeSpots, away: awaySpots),
              ),
              const SizedBox(height: 6),
              Text(match.homeAr, style: Brand.t(12, weight: FontWeight.w700, color: Brand.muted)),
              const SizedBox(height: 14),
            ] else
              const SizedBox(height: 10),
            _lineupSide(match.homeAr, lineup.home, showStarters: !onPitch),
            const SizedBox(height: 16),
            _lineupSide(match.awayAr, lineup.away, showStarters: !onPitch),
            const SizedBox(height: 12),
            Text(
              'تم سحب المصدر: PitchAPI',
              style: Brand.t(10.5, color: Brand.muted, height: 1.6),
            ),
          ],
        ),
      ),
    );
  }

  Widget _lineupSide(String team, LineupSide side, {required bool showStarters}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                team,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Brand.t(13.5, weight: FontWeight.w800),
              ),
            ),
            if (side.predicted) _chip('متوقع'),
            if (side.formation.isNotEmpty) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: Brand.line2,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  side.formation,
                  textDirection: TextDirection.ltr,
                  style: Brand.t(11.5, weight: FontWeight.w700, color: Brand.ink2),
                ),
              ),
            ],
          ],
        ),
        if (side.coach.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text('المدرب: ${side.coach}', style: Brand.t(11.5, color: Brand.muted, height: 1.6)),
        ],
        if (showStarters) ...[
          const SizedBox(height: 6),
          ...side.starters.map((p) => _playerRow(p)),
        ],
        if (side.subs.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('البدلاء', style: Brand.t(11.5, weight: FontWeight.w700, color: Brand.muted)),
          const SizedBox(height: 2),
          ...side.subs.map((p) => _playerRow(p, muted: true)),
        ],
      ],
    );
  }

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: Brand.greenSoft,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(text, style: Brand.t(10.5, weight: FontWeight.w700, color: Brand.greenDark)),
    );
  }

  /// لاعب واحد: رقم القميص في خانة ثابتة، والاسم لاتيني زي ما وصل.
  Widget _playerRow(LineupPlayer p, {bool muted = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 26,
            child: Text(
              p.shirt,
              textDirection: TextDirection.ltr,
              style: Brand.t(11.5, weight: FontWeight.w700, color: Brand.muted),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              p.name,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.right,
              style: Brand.t(
                12.5,
                weight: muted ? FontWeight.w500 : FontWeight.w600,
                color: muted ? Brand.muted : Brand.ink2,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// سطر معلومة واحدة: العنوان، وبعده القيمة. مفيش سطر من غير قيمة.
  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 62,
            child: Text(label, style: Brand.t(12.5, color: Brand.muted, height: 1.7)),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(value, style: Brand.t(13.5, weight: FontWeight.w700, height: 1.7)),
          ),
        ],
      ),
    );
  }

  /// فريق واحد: الشعار، الاسم، والنتيجة بتاعته في عنصر مستقل جوّه العمود نفسه.
  Widget _team(String name, String crest, String? score) {
    return Column(
      children: [
        Crest(url: crest, name: name, size: 54),
        const SizedBox(height: 8),
        Text(
          name,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Brand.t(14, weight: FontWeight.w700, height: 1.4),
        ),
        if (score != null) ...[
          const SizedBox(height: 6),
          Text(
            score,
            textDirection: TextDirection.ltr,
            style: Brand.t(26, weight: FontWeight.w800),
          ),
        ],
      ],
    );
  }
}
