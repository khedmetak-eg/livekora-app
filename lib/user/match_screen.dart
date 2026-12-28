import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_scope.dart';
import '../core/brand.dart';
import '../core/config.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../widgets/common.dart';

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
    final url = state.watchUrlFor(slug);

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
                      const Icon(Icons.live_tv, size: 18, color: Brand.green),
                      const SizedBox(width: 6),
                      Text('المشاهدة الرسمية', style: Brand.t(14, weight: FontWeight.w800)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (channel == null)
                    Text(
                      'سيتم الإعلان عن القناة. أول ما تتحدد هتظهر هنا.',
                      style: Brand.t(13, color: Brand.muted, height: 1.7),
                    )
                  else ...[
                    Text('شاهد على $channel', style: Brand.t(15, weight: FontWeight.w800)),
                    const SizedBox(height: 10),
                    if (url == null)
                      Text(
                        'القناة متسجلة، والرابط الرسمي هيتحط في مكتبة القنوات ويظهر هنا لوحده.',
                        style: Brand.t(12, color: Brand.muted, height: 1.7),
                      )
                    else
                      FilledButton.icon(
                        onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
                        icon: const Icon(Icons.open_in_new, size: 18),
                        label: const Text('افتح رابط المشاهدة'),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      'الرابط بيتفتح على القناة أو المنصة صاحبة الحقوق. التطبيق مابيعرضش فيديو ولا بث غير مرخّص.',
                      style: Brand.t(11, color: Brand.muted, height: 1.6),
                    ),
                  ],
                ],
              ),
            ),
          ),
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
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => launchUrl(
              Uri.parse('${AppConfig.siteUrl}match/$slug/'),
              mode: LaunchMode.externalApplication,
            ),
            icon: const Icon(Icons.public, size: 16),
            label: const Text('صفحة المباراة على الموقع'),
          ),
          const SizedBox(height: 10),
          Center(
            child: Text('بيانات النتائج: football-data.co.uk', style: Brand.t(11, color: Brand.muted)),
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
