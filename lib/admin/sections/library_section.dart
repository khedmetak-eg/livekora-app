import 'package:flutter/material.dart';

import '../../core/brand.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../admin_api.dart';

/// مكتبة الروابط: القناة والرابط مرة واحدة على السيرفر (جدول library)،
/// وقاعدة تقول لمين تروح. أول قاعدة تنطبق هي اللي بتكسب — نفس منطق الموقع.
class LibrarySection extends StatefulWidget {
  const LibrarySection({super.key, required this.api, required this.data});

  final AdminApi api;
  final AppData? data;

  @override
  State<LibrarySection> createState() => _LibrarySectionState();
}

class _LibrarySectionState extends State<LibrarySection> {
  List<Map<String, dynamic>> _rules = const [];
  bool _loading = true;
  bool _busy = false;
  String? _message;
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
      final rows = await widget.api.libraryRows();
      if (!mounted) return;
      setState(() {
        _rules = rows;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'مش قادر أقرأ المكتبة: $e';
        _loading = false;
      });
    }
  }

  List<MatchItem> get _upcoming {
    final d = widget.data;
    if (d == null) return const [];
    final all = <MatchItem>[...d.today, ...d.tomorrow];
    for (final l in d.leagues) {
      for (final m in l.upcoming) {
        if (!all.any((x) => x.slug == m.slug)) all.add(m);
      }
    }
    all.sort((a, b) => '${a.date} ${hhmm(a.time)}'.compareTo('${b.date} ${hhmm(b.time)}'));
    return all.take(40).toList();
  }

  String _str(Map<String, dynamic> row, String key) => '${row[key] ?? ''}'.trim();

  Map<String, dynamic>? _ruleFor(MatchItem m) {
    for (final r in _rules) {
      final league = _str(r, 'league');
      if (league.isNotEmpty && league != m.leagueSlug) continue;
      final from = hhmm(_str(r, 'from_time'));
      final to = hhmm(_str(r, 'to_time'));
      if (from.isNotEmpty && to.isNotEmpty) {
        final t = hhmm(m.time);
        if (t.isEmpty || t.compareTo(from) < 0 || t.compareTo(to) > 0) continue;
      }
      return r;
    }
    return null;
  }

  Future<void> _addRule() async {
    final channel = TextEditingController();
    final url = TextEditingController();
    final from = TextEditingController();
    final to = TextEditingController();
    String league = '';
    String? problem;
    final leagues = widget.data?.leagues ?? const <LeagueData>[];

    await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('قناة جديدة', style: Brand.t(16, weight: FontWeight.w800)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: channel,
                  decoration: const InputDecoration(labelText: 'اسم القناة (beIN SPORTS 1)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: url,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(labelText: 'الرابط الرسمي'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: league,
                  decoration: const InputDecoration(labelText: 'الدوري'),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('كل الدوريات')),
                    for (final l in leagues)
                      DropdownMenuItem(value: l.slug, child: Text(l.name, style: Brand.t(13))),
                  ],
                  onChanged: (v) => setLocal(() => league = v ?? ''),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: from,
                        textDirection: TextDirection.ltr,
                        decoration: const InputDecoration(labelText: 'من (HH:MM)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: to,
                        textDirection: TextDirection.ltr,
                        decoration: const InputDecoration(labelText: 'إلى (HH:MM)'),
                      ),
                    ),
                  ],
                ),
                if (problem != null) ...[
                  const SizedBox(height: 8),
                  Text(problem!, style: Brand.t(12, color: Brand.live)),
                ],
              ],
            ),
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
                  await widget.api.addLibraryChannel(
                    channel: channel.text,
                    url: link,
                    league: league,
                    from: from.text,
                    to: to.text,
                  );
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  setLocal(() => problem = 'مش قادر أضيف: $e');
                }
              },
              child: const Text('إضافة'),
            ),
          ],
        ),
      ),
    );
    await _load();
  }

  Future<void> _publish() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    var done = 0;
    var failed = 0;
    for (final m in _upcoming) {
      final rule = _ruleFor(m);
      if (rule == null) continue;
      final channel = _str(rule, 'channel');
      final url = safeUrl(_str(rule, 'url')) ?? '';
      if (channel.isEmpty || url.isEmpty) continue;
      try {
        await widget.api.setBroadcast(m.slug, channel, url);
        done++;
      } catch (_) {
        failed++;
      }
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _message = failed == 0
          ? 'اتنشرت $done مباراة على الموقع.'
          : 'اتنشرت $done، وفشلت $failed — اتأكد إنك داخل بحساب صاحب الموقع.';
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final upcoming = _upcoming;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
        children: [
          Text(
            'حط القناة والرابط مرة واحدة، وحدد لمين تنطبق. أول قاعدة تنطبق هي اللي بتكسب، والتوزيع بيتحفظ على السيرفر لما تدوس نشر.',
            style: Brand.t(12, color: Brand.muted, height: 1.7),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                  onPressed: _busy ? null : _publish,
                  icon: _busy
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.publish, size: 18),
                  label: const Text('نشر الروابط على الموقع'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                onPressed: _addRule,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('قناة'),
              ),
            ],
          ),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_message!, style: Brand.t(12, color: Brand.green)),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, style: Brand.t(12, color: Brand.live)),
            ),
          const SizedBox(height: 14),
          Text('القنوات (${_rules.length})', style: Brand.t(15, weight: FontWeight.w800)),
          const SizedBox(height: 6),
          if (_rules.isEmpty)
            Text('مفيش قنوات لسه. ضيف قناة وحدد دوري أو سيبها لكل الدوريات.',
                style: Brand.t(12.5, color: Brand.muted)),
          for (final r in _rules)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(_str(r, 'channel'), style: Brand.t(14, weight: FontWeight.w700)),
                subtitle: Text(
                  '${_str(r, 'league').isEmpty ? 'كل الدوريات' : _str(r, 'league')}'
                  '${_str(r, 'from_time').isEmpty ? '' : ' · من ${_str(r, 'from_time')} إلى ${_str(r, 'to_time')}'}\n${_str(r, 'url')}',
                  style: Brand.t(11.5, color: Brand.muted),
                ),
                isThreeLine: true,
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, size: 20),
                  onPressed: () async {
                    final id = _str(r, 'id');
                    if (id.isEmpty) return;
                    await widget.api.deleteLibraryChannel(id);
                    await _load();
                  },
                ),
              ),
            ),
          const SizedBox(height: 14),
          Text('التوزيع المتوقع', style: Brand.t(15, weight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('كل مباراة هتاخد إيه وليه — راجعه قبل النشر.',
              style: Brand.t(11.5, color: Brand.muted)),
          const SizedBox(height: 8),
          for (final m in upcoming)
            Builder(builder: (context) {
              final rule = _ruleFor(m);
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Theme.of(context).dividerTheme.color ?? Brand.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${m.homeAr} × ${m.awayAr}',
                        style: Brand.t(13, weight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(
                      rule == null
                          ? '${m.league} · ${arTime(m.time)} — سيتم الإعلان عن القناة'
                          : '${m.league} · ${arTime(m.time)} — شاهد على ${_str(rule, 'channel')}',
                      style: Brand.t(11, color: rule == null ? Brand.amber : Brand.green),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}
