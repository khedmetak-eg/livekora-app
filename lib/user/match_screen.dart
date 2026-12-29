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
    final events = state.data?.eventsFor(slug) ?? const <MatchEvent>[];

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
                    // نفس القاعدة اللي في الكارت: الحالة الحية أهم من النتيجة،
                    // عشان القايمة وصفحة المباراة يقولوا نفس الكلام.
                    '${arDate(match.date)} · ${match.live ? 'مباشر' : match.played ? 'انتهت' : arTime(match.time)}',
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
            _LineupCard(
              lineup: lineup,
              match: match,
              events: events,
            ),
          ],
          if (lineup != null && events.any((e) => e.isGoal)) ...[
            const SizedBox(height: 12),
            _GoalsCard(lineup: lineup, match: match, events: events),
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

/// كارت التشكيل: تابين للفريقين، ملعب للفريق اللي مختار، والبدلاء تحته.
class _LineupCard extends StatefulWidget {
  const _LineupCard({
    required this.lineup,
    required this.match,
    this.events = const [],
  });

  final Lineup lineup;
  final MatchItem match;

  /// أحداث المباراة كلها، والكارت بيفلتر منها الجهة اللي بتترسم.
  final List<MatchEvent> events;

  @override
  State<_LineupCard> createState() => _LineupCardState();
}

class _LineupCardState extends State<_LineupCard> {
  int _side = 0;

  @override
  Widget build(BuildContext context) {
    final lineup = widget.lineup;
    final match = widget.match;
    final current = _side == 0 ? lineup.home : lineup.away;
    final team = _side == 0 ? match.homeAr : match.awayAr;
    final canPitch = current.hasPitch;
    final sideEvents = widget.events.where((e) => e.side == (_side == 0 ? 'home' : 'away')).toList();
    // البدلاء اللي دخلوا: سهم أزرق طالع جنب اسمهم في القايمة.
    final cameOn = <String, MatchEvent>{
      for (final e in sideEvents)
        if (e.isSub && e.onId.isNotEmpty) e.onId: e,
    };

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
                const Spacer(),
                if (current.predicted) _chip('متوقع'),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _tab(match.homeAr, 0)),
                const SizedBox(width: 8),
                Expanded(child: _tab(match.awayAr, 1)),
              ],
            ),
            const SizedBox(height: 10),
            if (canPitch)
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: TeamPitch(
                  starters: current.starters,
                  formation: current.formation,
                  events: sideEvents,
                ),
              )
            else ...[
              Row(
                children: [
                  Expanded(
                    child: Text(team, style: Brand.t(13.5, weight: FontWeight.w800)),
                  ),
                  if (current.formation.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: Brand.line2,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        current.formation,
                        textDirection: TextDirection.ltr,
                        style: Brand.t(11.5, weight: FontWeight.w700, color: Brand.ink2),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              ...current.starters.map((p) => _playerRow(p)),
            ],
            if (current.coach.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('المدرب: ${current.coach}',
                  style: Brand.t(11.5, color: Brand.muted, height: 1.6)),
            ],
            if (current.subs.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('البدلاء', style: Brand.t(11.5, weight: FontWeight.w700, color: Brand.muted)),
              const SizedBox(height: 2),
              ...current.subs.map((p) => _playerRow(p, muted: true, onEvent: cameOn[p.id])),
            ],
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

  Widget _tab(String name, int index) {
    final active = _side == index;
    return GestureDetector(
      onTap: () => setState(() => _side = index),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? Brand.green : Brand.line2,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Brand.t(
            12.5,
            weight: FontWeight.w800,
            color: active ? Colors.white : Brand.ink2,
          ),
        ),
      ),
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

  /// لاعب واحد في القايمة: رقم القميص في خانة ثابتة، والاسم لاتيني زي ما وصل.
  Widget _playerRow(LineupPlayer p, {bool muted = false, MatchEvent? onEvent}) {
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
          if (onEvent != null) ...[
            const Icon(Icons.arrow_upward, size: 11, color: Color(0xFF1E88E5)),
            const SizedBox(width: 2),
            Text(
              onEvent.minute,
              textDirection: TextDirection.ltr,
              style: Brand.t(10, weight: FontWeight.w700, color: const Color(0xFF1E88E5)),
            ),
            const SizedBox(width: 4),
          ],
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
}

/// كارت الأهداف: كل هدف بدقيقته وصاحبه، وصانعه لو المصدر جاب صانع.
///
/// الهدف اللي صاحبه مش في التشكيل مابيتكتبش خالص (مفيش سطر من غير اسم)،
/// والهدف اللي المصدر مابعتش له صانع بيتكتب من غير سطر صناعة — مفيش سطر
/// فاضي ولا اسم بيتحسب من الدقيقة ولا من اللاعب اللي جنبه.
class _GoalsCard extends StatelessWidget {
  const _GoalsCard({
    required this.lineup,
    required this.match,
    required this.events,
  });

  final Lineup lineup;
  final MatchItem match;
  final List<MatchEvent> events;

  @override
  Widget build(BuildContext context) {
    final names = <String, String>{};
    for (final side in [lineup.home, lineup.away]) {
      for (final p in [...side.starters, ...side.subs]) {
        if (p.id.isNotEmpty && p.name.isNotEmpty) names[p.id] = p.name;
      }
    }
    final home = _rows('home', names);
    final away = _rows('away', names);
    if (home.isEmpty && away.isEmpty) return const SizedBox.shrink();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.sports_soccer, size: 18, color: Brand.green),
                const SizedBox(width: 6),
                Text('الأهداف', style: Brand.t(14, weight: FontWeight.w800)),
              ],
            ),
            if (home.isNotEmpty) ...[
              const SizedBox(height: 8),
              _team(match.homeAr),
              ...home,
            ],
            if (away.isNotEmpty) ...[
              const SizedBox(height: 8),
              _team(match.awayAr),
              ...away,
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _rows(String side, Map<String, String> names) {
    return [
      for (final e in events)
        if (e.side == side && e.isGoal && names.containsKey(e.playerId))
          _row(e, names[e.playerId]!),
    ];
  }

  Widget _team(String name) => Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 2),
        child: Text(name, style: Brand.t(11.5, weight: FontWeight.w700, color: Brand.muted)),
      );

  /// سطر هدف واحد: الدقيقة، علامة نوع الهدف، اسم صاحبه، وصانعه لو موجود.
  Widget _row(MatchEvent e, String scorer) {
    final color = switch (e.type) {
      'penalty' => Brand.amber,
      'own' => Brand.live,
      _ => Brand.green,
    };
    final label = e.type == 'own' ? '$scorer (في مرماه)' : scorer;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 34,
            child: Text(
              e.minute,
              textDirection: TextDirection.ltr,
              style: Brand.t(11.5, weight: FontWeight.w800, color: Brand.muted, height: 1.6),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Icon(Icons.sports_soccer, size: 13, color: color),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Brand.t(12.5, weight: FontWeight.w700, color: Brand.ink2, height: 1.6)),
                if (e.assistName.isNotEmpty)
                  Text(
                    'صناعة: ${e.assistName}',
                    style: Brand.t(11, color: Brand.muted, height: 1.6),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
