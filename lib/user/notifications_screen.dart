import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/brand.dart';
import '../core/models.dart';
import '../core/push.dart';
import '../widgets/common.dart';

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

  /// الفرق من مباريات التطبيق نفسها: السلَغ هو المفتاح اللي بنشترك بيه،
  /// والشعار والدوري بييجوا من نفس المباراة.
  List<_Team> _teamsFrom(AppData? data) {
    final seen = <String, _Team>{};
    if (data != null) {
      for (final list in data.days.values) {
        for (final m in list) {
          if (m.homeSlug.isNotEmpty) {
            seen[m.homeSlug] = _Team(m.homeSlug, m.homeAr, m.homeCrest, m.leagueSlug, m.league);
          }
          if (m.awaySlug.isNotEmpty) {
            seen[m.awaySlug] = _Team(m.awaySlug, m.awayAr, m.awayCrest, m.leagueSlug, m.league);
          }
        }
      }
    }
    final out = seen.values.toList()..sort((a, b) => arKey(a.name).compareTo(arKey(b.name)));
    return out;
  }

  /// ترتيب عربي: بنشيل التشكيل ونوحّد الألف والهمزة والتاء المربوطة والياء،
  /// عشان «أحمد» و«احمد» و«إسماعيل» يقعوا في مكانهم الصح في القايمة.
  static String arKey(String input) {
    var t = input.trim();
    const marks = [
      '\u064B', '\u064C', '\u064D', '\u064E', '\u064F',
      '\u0650', '\u0651', '\u0652', '\u0670', '\u0640',
    ];
    for (final m in marks) {
      t = t.replaceAll(m, '');
    }
    return t
        .replaceAll(RegExp('[أإآٱ]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll('ئ', 'ي')
        .replaceAll('ؤ', 'و');
  }

  /// الأقسام: كل دوري بفرقه. الدوري المصري الأول وبعده الباقي بالاسم العربي.
  List<_Section> _sections() {
    final byLeague = <String, List<_Team>>{};
    for (final t in _all) {
      (byLeague[t.leagueSlug] ??= <_Team>[]).add(t);
    }
    final out = byLeague.entries
        .where((e) => e.value.isNotEmpty)
        .map((e) => _Section(
              e.key,
              e.value.first.league,
              e.value..sort((a, b) => arKey(a.name).compareTo(arKey(b.name))),
            ))
        .toList();
    out.sort((a, b) {
      const egypt = 'egyptian-premier-league';
      if (a.slug == egypt) return -1;
      if (b.slug == egypt) return 1;
      return arKey(a.name).compareTo(arKey(b.name));
    });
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
                const SizedBox(height: 6),
                for (final sec in _sections()) ...[
                  const SizedBox(height: 10),
                  _sectionHeader(sec),
                  const SizedBox(height: 6),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: GridView.count(
                        crossAxisCount: 3,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        childAspectRatio: 1.15,
                        children: [for (final t in sec.teams) _tile(t)],
                      ),
                    ),
                  ),
                ],
              ],
            ),
    );
  }

  /// رأس القسم: شعار الدوري واسمه. مفيش شعار لدوري في أي مصدر، فالشعار
  /// دايرة بحرف الاسم — علامة مقصودة، مش مربع فاضي.
  Widget _sectionHeader(_Section sec) {
    return Row(
      children: [
        SizedBox(
          width: 24,
          height: 24,
          child: Image.asset(
            'assets/leagues/${sec.slug}.png',
            width: 24,
            height: 24,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            errorBuilder: (_, __, ___) => Monogram(sec.name, size: 24),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(sec.name, style: Brand.t(12.5, weight: FontWeight.w800, color: Brand.ink2)),
        ),
      ],
    );
  }

  /// خانة فريق: الشعار، النجمة كزر اختيار على حرف الشعار، والاسم تحته.
  Widget _tile(_Team t) {
    final picked = _teams.contains(t.slug);
    return Material(
      color: Brand.line2.withOpacity(0.45),
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: InkWell(
              onTap: _enabled ? () => _toggleTeam(t.slug) : null,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(2, 6, 2, 6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Crest(url: t.crest, name: t.name, size: 36),
                    const SizedBox(height: 4),
                    Text(
                      t.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: Brand.t(10.5, weight: FontWeight.w700, height: 1.35, color: Brand.ink2),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: Semantics(
              button: true,
              selected: picked,
              label: picked ? 'إلغاء اختيار ${t.name}' : 'اختيار ${t.name}',
              child: Material(
                color: Colors.transparent,
                child: InkResponse(
                  customBorder: const CircleBorder(),
                  radius: 22,
                  onTap: _enabled ? () => _toggleTeam(t.slug) : null,
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Center(
                      child: Icon(
                        picked ? Icons.star_rounded : Icons.star_border_rounded,
                        size: 20,
                        color: picked ? _gold : Brand.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

}

/// لون النجمة المختارة.
const Color _gold = Color(0xFFE0A200);

class _Section {
  const _Section(this.slug, this.name, this.teams);

  final String slug;
  final String name;
  final List<_Team> teams;
}

class _Team {
  const _Team(this.slug, this.name, this.crest, this.leagueSlug, this.league);

  final String slug;
  final String name;
  final String crest;
  final String leagueSlug;
  final String league;
}
