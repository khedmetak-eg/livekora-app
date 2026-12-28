import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_scope.dart';
import '../core/brand.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../widgets/common.dart';

class NewsScreen extends StatelessWidget {
  const NewsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final items = state.visibleNews;
    return Scaffold(
      appBar: AppBar(
        title: const Text('أخبار'),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            onPressed: state.refreshing ? null : state.refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: state.refresh,
        child: items.isEmpty
            ? ListView(
                padding: const EdgeInsets.all(16),
                children: const [EmptyCard(text: 'مفيش أخبار منشورة دلوقتي.')],
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
                itemCount: items.length + 1,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  if (i == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        'موجزات مكتوبة بالعربي من نتائج الجولات وجداول الترتيب، وكل خبر مكتوب مصدره. مفيش نص منقول ولا فيديو.',
                        style: Brand.t(12.5, color: Brand.muted, height: 1.7),
                      ),
                    );
                  }
                  final n = items[i - 1];
                  return _NewsCard(item: n);
                },
              ),
      ),
    );
  }
}

/// الكيكر ممكن ييجي تاريخ ISO من الموقع — بنعرضه بالعربي زي باقي التواريخ.
String _kickerText(String kicker) {
  final raw = kicker.trim();
  if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(raw)) return arDate(raw);
  return raw;
}

class _NewsCard extends StatelessWidget {
  const _NewsCard({required this.item});

  final NewsItem item;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => NewsDetailScreen(item: item)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (item.kicker.isNotEmpty)
                Text(_kickerText(item.kicker), style: Brand.t(11.5, weight: FontWeight.w700, color: Brand.green)),
              const SizedBox(height: 6),
              Text(item.title, style: Brand.t(16, weight: FontWeight.w800, height: 1.45)),
              const SizedBox(height: 8),
              Text(
                item.paragraphs.isEmpty ? '' : item.paragraphs.first,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: Brand.t(13, color: Brand.ink2, height: 1.8),
              ),
              if (item.sourceName.isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(Icons.link, size: 13, color: Brand.muted),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'المصدر: ${item.sourceName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Brand.t(11, color: Brand.muted),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class NewsDetailScreen extends StatelessWidget {
  const NewsDetailScreen({super.key, required this.item});

  final NewsItem item;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('خبر')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          if (item.kicker.isNotEmpty)
            Text(_kickerText(item.kicker), style: Brand.t(12, weight: FontWeight.w700, color: Brand.green)),
          const SizedBox(height: 8),
          Text(item.title, style: Brand.t(20, weight: FontWeight.w800, height: 1.4)),
          const SizedBox(height: 14),
          for (final p in item.paragraphs)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                p,
                style: Brand.t(14.5, color: Brand.ink2, height: 1.95),
              ),
            ),
          const SizedBox(height: 12),
          if (item.sourceUrl.isNotEmpty)
            OutlinedButton.icon(
              onPressed: () => launchUrl(Uri.parse(item.sourceUrl), mode: LaunchMode.externalApplication),
              icon: const Icon(Icons.open_in_new, size: 16),
              label: Text(item.sourceName.isEmpty ? 'المصدر' : item.sourceName),
            ),
        ],
      ),
    );
  }
}
