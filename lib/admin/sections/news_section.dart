import 'package:flutter/material.dart';

import '../../core/brand.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../admin_api.dart';

/// قسم الأخبار: يكتب خبر بنفسه، ويخفي أو يمسح أي خبر — المكتوب أو المولّد.
class NewsSection extends StatefulWidget {
  const NewsSection({super.key, required this.api, required this.generated});

  final AdminApi api;
  final List<NewsItem> generated;

  @override
  State<NewsSection> createState() => _NewsSectionState();
}

class _NewsSectionState extends State<NewsSection> {
  List<Map<String, dynamic>> _manual = const [];
  Set<String> _hidden = const {};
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
      final rows = await widget.api.newsRows();
      final hidden = await widget.api.hiddenKeys();
      if (!mounted) return;
      setState(() {
        _manual = rows;
        _hidden = hidden;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'مش قادر أقرأ الأخبار: $e';
        _loading = false;
      });
    }
  }

  Future<void> _compose() async {
    final title = TextEditingController();
    final body = TextEditingController();
    String? problem;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('خبر جديد', style: Brand.t(16, weight: FontWeight.w800)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: title,
                  decoration: const InputDecoration(labelText: 'العنوان'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: body,
                  minLines: 5,
                  maxLines: 12,
                  decoration: const InputDecoration(labelText: 'النص (سطر فاضي بين الفقرات)'),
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
                if (title.text.trim().length < 6) {
                  setLocal(() => problem = 'العنوان قصير.');
                  return;
                }
                if (body.text.trim().length < 20) {
                  setLocal(() => problem = 'النص قصير.');
                  return;
                }
                try {
                  await widget.api.addNews(title.text.trim(), body.text.trim());
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  setLocal(() => problem = 'مش قادر أنشر: $e');
                }
              },
              child: const Text('نشر'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('اتنشر على صفحة الأخبار.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
      children: [
        FilledButton.icon(
          onPressed: _compose,
          icon: const Icon(Icons.edit_note, size: 20),
          label: const Text('اكتب خبر جديد'),
        ),
        if (_loading) const Padding(padding: EdgeInsets.only(top: 10), child: LinearProgressIndicator(minHeight: 2)),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(_error!, style: Brand.t(12, color: Brand.live)),
          ),
        const SizedBox(height: 16),
        Text('أخبارك', style: Brand.t(15, weight: FontWeight.w800)),
        const SizedBox(height: 6),
        if (!_loading && _manual.isEmpty)
          Text('مفيش أخبار مكتوبة بإيدك لسه.', style: Brand.t(12.5, color: Brand.muted)),
        for (final row in _manual)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text('${row['title'] ?? ''}', style: Brand.t(13.5, weight: FontWeight.w700)),
              subtitle: Text(
                row['hidden'] == true ? 'مخفي من الموقع' : 'ظاهر على الموقع',
                style: Brand.t(11.5, color: row['hidden'] == true ? Brand.amber : Brand.green),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: row['hidden'] == true ? 'إظهار' : 'إخفاء',
                    icon: Icon(row['hidden'] == true ? Icons.visibility_off : Icons.visibility, size: 19),
                    onPressed: () async {
                      await widget.api.setNewsHidden('${row['id']}', row['hidden'] != true);
                      await _load();
                    },
                  ),
                  IconButton(
                    tooltip: 'مسح',
                    icon: const Icon(Icons.delete_outline, size: 19),
                    onPressed: () async {
                      await widget.api.deleteNews('${row['id']}');
                      await _load();
                    },
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 16),
        Text('الأخبار المولّدة', style: Brand.t(15, weight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text('بتتولد من نتائج الجولات. تقدر تخفي أي واحد منها من غير ما يتغير المولّد نفسه.',
            style: Brand.t(11.5, color: Brand.muted)),
        const SizedBox(height: 8),
        for (final g in widget.generated)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: SwitchListTile(
              value: !_hidden.contains(hashKey(g.title)),
              onChanged: (visible) async {
                await widget.api.setGeneratedHidden(hashKey(g.title), !visible);
                await _load();
              },
              title: Text(g.title, style: Brand.t(13, weight: FontWeight.w600)),
              subtitle: Text(g.kicker, style: Brand.t(11, color: Brand.muted)),
            ),
          ),
      ],
    );
  }
}
