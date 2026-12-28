import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/brand.dart';
import '../core/models.dart';
import '../core/push.dart';

/// شاشة الإشعارات: إذن مرة واحدة، بعدين فريق (أو تلاتة)، وكل نوع إشعار ليه
/// مفتاح لوحده — الأهداف والجزاء وهدف في مرماه والحمرا والشوطين والنهاية
/// مفتوحة، والصفرا والتبديلات مقفولة.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, this.firstRun = false});

  /// أول فتح للتطبيق: بنطلب الإذن هنا مرة واحدة وبس.
  final bool firstRun;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _push = PushService.instance;

  bool _loading = true;
  bool _ready = false;
  bool _enabled = false;
  Set<String> _cats = const <String>{};
  List<String> _teams = [];
  List<_Team> _all = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final picked = await _push.teams();
    final enabled = await _push.enabled();
    final cats = await _push.cats();
    if (!mounted) return;
    setState(() {
      _ready = _push.ready;
      _enabled = enabled;
      _cats = cats;
      _teams = picked;
      _all = _teamsFrom(AppScope.of(context).data);
      _loading = false;
    });
  }

  /// الفرق من مباريات التطبيق نفسها: السلَغ هو المفتاح اللي بنشترك بيه.
  List<_Team> _teamsFrom(AppData? data) {
    final seen = <String, _Team>{};
    if (data != null) {
      for (final list in data.days.values) {
        for (final m in list) {
          if (m.homeSlug.isNotEmpty) {
            seen[m.homeSlug] = _Team(m.homeSlug, m.homeAr);
          }
          if (m.awaySlug.isNotEmpty) {
            seen[m.awaySlug] = _Team(m.awaySlug, m.awayAr);
          }
        }
      }
    }
    final out = seen.values.toList()..sort((a, b) => a.name.compareTo(b.name));
    return out;
  }

  Future<void> _turnOn(bool on) async {
    if (on && !_enabled) {
      final ok = await _push.askPermission();
      if (!mounted) return;
      setState(() => _enabled = ok);
      if (!ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('الإشعارات مقفولة من إعدادات الأندرويد.')),
        );
      }
      return;
    }
    setState(() => _enabled = on);
  }

  Future<void> _toggleTeam(String slug) async {
    final next = [..._teams];
    if (next.contains(slug)) {
      next.remove(slug);
    } else {
      if (next.length >= PushService.maxTeams) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تلات فرق بحد أقصى.')),
        );
        return;
      }
      next.add(slug);
    }
    setState(() => _teams = next);
    await _push.saveTeams(next);
  }

  Future<void> _setCat(String key, bool on) async {
    setState(() {
      final next = {..._cats};
      if (on) {
        next.add(key);
      } else {
        next.remove(key);
      }
      _cats = next;
    });
    await _push.setCat(key, on);
  }

  @override
  Widget build(BuildContext context) {
    // البيانات بتوصل بعد فتح الشاشة، فالقايمة بتتبني هنا كل مرة عشان متفضلش فاضية.
    final teams = _teamsFrom(AppScope.of(context).data);
    if (!_loading && teams.length != _all.length) {
      _all = teams;
    }
    return Scaffold(
      appBar: AppBar(
        title: Text('الإشعارات', style: Brand.t(15, weight: FontWeight.w700)),
        actions: [
          if (widget.firstRun)
            TextButton(
              onPressed: () => Navigator.of(context).maybePop(),
              child: Text('تخطي', style: Brand.t(13, color: Brand.muted)),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.notifications_active_outlined, size: 18, color: Brand.green),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text('إشعارات فريقي',
                                  style: Brand.t(14, weight: FontWeight.w800)),
                            ),
                            Switch(value: _enabled, onChanged: _turnOn),
                          ],
                        ),
                        Text(
                          _ready
                              ? 'هدف أو بطاقة حمرا لفريقك توصلك على طول.'
                              : 'الإشعارات مش متاحة في النسخة دي.',
                          style: Brand.t(12, color: Brand.muted, height: 1.7),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text('أنواع الإشعارات',
                              style: Brand.t(13.5, weight: FontWeight.w800)),
                        ),
                        ...PushService.categories.map((c) => Row(
                              children: [
                                Expanded(
                                  child: Text(c.label,
                                      style: Brand.t(13, weight: FontWeight.w600, height: 1.9)),
                                ),
                                Switch(
                                  value: _cats.contains(c.key),
                                  onChanged: (_enabled && _teams.isNotEmpty)
                                      ? (v) => _setCat(c.key, v)
                                      : null,
                                ),
                              ],
                            )),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text('اختار فريقك', style: Brand.t(13.5, weight: FontWeight.w800)),
                Text('تلات فرق بحد أقصى', style: Brand.t(11.5, color: Brand.muted)),
                const SizedBox(height: 8),
                ..._all.map((t) => _teamRow(t)),
              ],
            ),
    );
  }

  Widget _teamRow(_Team t) {
    final picked = _teams.contains(t.slug);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: InkWell(
        onTap: _enabled ? () => _toggleTeam(t.slug) : null,
        child: Row(
          children: [
            Icon(
              picked ? Icons.check_box : Icons.check_box_outline_blank,
              size: 20,
              color: picked ? Brand.green : Brand.muted,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(t.name, style: Brand.t(13, weight: FontWeight.w600, height: 1.9)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Team {
  const _Team(this.slug, this.name);

  final String slug;
  final String name;
}
