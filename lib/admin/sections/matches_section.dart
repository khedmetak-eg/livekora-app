import 'package:flutter/material.dart';

import '../../core/brand.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../admin_api.dart';

/// قسم المباريات: كل مباراة قادمة، والرابط الحالي بتاعها، وتعديله.
class MatchesSection extends StatefulWidget {
  const MatchesSection({super.key, required this.api, required this.data});

  final AdminApi api;
  final AppData? data;

  @override
  State<MatchesSection> createState() => _MatchesSectionState();
}

class _MatchesSectionState extends State<MatchesSection> {
  Map<String, Broadcast> _links = const {};
  Map<String, String> _library = const {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final links = await widget.api.broadcasts();
      final libraryRows = await widget.api.libraryRows();
      final library = <String, String>{};
      for (final row in libraryRows) {
        final ch = '${row['channel'] ?? ''}'.trim().toLowerCase();
        final url = '${row['url'] ?? ''}'.trim();
        if (ch.isNotEmpty && url.isNotEmpty) library[ch] = url;
      }
      if (!mounted) return;
      setState(() {
        _links = links;
        _library = library;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'مش قادر أقرأ الروابط: $e';
        _loading = false;
      });
    }
  }

  List<MatchItem> get _matches {
    final d = widget.data;
    if (d == null) return const [];
    final all = <MatchItem>[...d.today, ...d.tomorrow];
    for (final l in d.leagues) {
      for (final m in l.upcoming) {
        if (!all.any((x) => x.slug == m.slug)) all.add(m);
      }
    }
    all.sort((a, b) => '${a.date} ${a.time}'.compareTo('${b.date} ${b.time}'));
    return all;
  }

  Future<void> _edit(MatchItem m) async {
    final current = _links[m.slug];
    final channel = TextEditingController(text: current?.channel ?? '');
    final url = TextEditingController(text: current?.url ?? '');
    String? problem;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('${m.homeAr} × ${m.awayAr}', style: Brand.t(15, weight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${m.league} · ${arDate(m.date)} · ${arTime(m.time)}',
                  style: Brand.t(12, color: Brand.muted)),
              const SizedBox(height: 12),
              TextField(
                controller: channel,
                decoration: const InputDecoration(labelText: 'اسم القناة (beIN Sports 1)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: url,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(labelText: 'رابط المشاهدة الرسمي'),
              ),
              if (problem != null) ...[
                const SizedBox(height: 8),
                Text(problem!, style: Brand.t(12, color: Brand.live)),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            TextButton(
              onPressed: () async {
                final link = safeUrl(url.text);
                if (channel.text.trim().isEmpty) {
                  setLocal(() => problem = 'اكتب اسم القناة.');
                  return;
                }
                if (link == null) {
                  setLocal(() => problem = 'الرابط لازم يبدأ بـ http أو https.');
                  return;
                }
                try {
                  await widget.api.setBroadcast(m.slug, channel.text.trim(), link);
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  setLocal(() => problem = 'مش قادر أحفظ: $e');
                }
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('اتحفظ، والموقع هيظهره على طول.')),
        );
      }
    }
  }

  String _resolvedUrl(String slug) {
    final b = _links[slug];
    if (b == null) return '';
    final direct = safeUrl(b.url);
    if (direct != null) return direct;
    return _library[b.channel.trim().toLowerCase()] ?? '';
  }

  String _linkLabel(MatchItem m) {
    final b = _links[m.slug];
    if (b == null || b.channel.trim().isEmpty) {
      return 'مفيش رابط — سيتم الإعلان عن القناة';
    }
    final url = _resolvedUrl(m.slug);
    return url.isEmpty ? 'شاهد على ${b.channel}' : 'شاهد على ${b.channel} · $url';
  }

  @override
  Widget build(BuildContext context) {
    if (widget.data == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _error ?? 'بجيب قائمة المباريات…',
            textAlign: TextAlign.center,
            style: Brand.t(13, color: Brand.muted),
          ),
        ),
      );
    }
    final matches = _matches;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
        children: [
          if (_loading) const LinearProgressIndicator(minHeight: 2),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(_error!, style: Brand.t(12, color: Brand.live)),
            ),
          Text(
            'الرابط اللي بيتحفظ هنا هو اللي الموقع والتطبيق بيعرضوه. مباراة من غير رابط بتظهر بـ«سيتم الإعلان عن القناة». (${_links.length} رابط محفوظ)',
            style: Brand.t(12, color: Brand.muted, height: 1.7),
          ),
          const SizedBox(height: 10),
          for (final m in matches)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text('${m.homeAr} × ${m.awayAr}', style: Brand.t(14, weight: FontWeight.w700)),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 3),
                    Text('${m.league} · ${arDate(m.date)} · ${arTime(m.time)}',
                        style: Brand.t(11.5, color: Brand.muted)),
                    const SizedBox(height: 3),
                    Text(
                      _linkLabel(m),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Brand.t(11.5, color: _links[m.slug] == null ? Brand.amber : Brand.green),
                    ),
                  ],
                ),
                trailing: IconButton(
                  tooltip: 'تعديل الرابط',
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  onPressed: () => _edit(m),
                ),
                onTap: () => _edit(m),
              ),
            ),
        ],
      ),
    );
  }
}
