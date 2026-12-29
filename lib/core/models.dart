/// نماذج بيانات التطبيق. كلها بتيجي من data.json اللي بيتولد من الموقع،
/// ما عدا الروابط (broadcasts) والأخبار المكتوبة والإعدادات — دي من سوبابيز.
library;

int? _i(dynamic v) => v is int ? v : (v is num ? v.toInt() : int.tryParse('${v ?? ''}'));

String _s(dynamic v) => v == null ? '' : '$v';

double? _d(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse('$v');
}

/// الشعار في التطبيق بيتقري من assets/crests/<slug>.png، فمحتاجين اسم الملف بس.
/// البيانات بتبعت السلَغ (أقصر) أو الرابط الكامل، والاتنين بيشتغلوا.
String _crestOf(dynamic url, dynamic slug) {
  final u = _s(url).trim();
  if (u.isNotEmpty) return u;
  final s = _s(slug).trim();
  return s.isEmpty ? '' : '/crests/$s.png';
}

class MatchItem {
  MatchItem({
    required this.slug,
    required this.date,
    required this.time,
    required this.leagueSlug,
    required this.league,
    required this.homeAr,
    required this.awayAr,
    required this.status,
    this.hg,
    this.ag,
    this.summary = '',
    this.stats = '',
    this.homeCrest = '',
    this.awayCrest = '',
    this.homeSlug = '',
    this.awaySlug = '',
    this.referee = '',
    this.round = '',
    this.venue = '',
    this.live = false,
  });

  final String slug;
  final String date;
  final String time;
  final String leagueSlug;
  final String league;
  final String homeAr;
  final String awayAr;
  final String status;
  final int? hg;
  final int? ag;
  final String summary;
  final String stats;
  final String homeCrest;
  final String awayCrest;
  final String homeSlug;
  final String awaySlug;
  final String referee;
  final String round;
  final String venue;

  /// بتتحدد وقت التشغيل من live.json، مش من الملف المبني.
  final bool live;

  bool get played => hg != null && ag != null;

  /// نسخة بالحالة والنتيجة الجديدة، وباقي الحقول زي ما هي.
  MatchItem withLive({required bool live, String? status, int? hg, int? ag}) => MatchItem(
        slug: slug,
        date: date,
        time: time,
        leagueSlug: leagueSlug,
        league: league,
        homeAr: homeAr,
        awayAr: awayAr,
        status: status ?? this.status,
        hg: hg ?? this.hg,
        ag: ag ?? this.ag,
        summary: summary,
        stats: stats,
        homeCrest: homeCrest,
        awayCrest: awayCrest,
        homeSlug: homeSlug,
        awaySlug: awaySlug,
        referee: referee,
        round: round,
        venue: venue,
        live: live,
      );
  bool get isToday => status == 'today';

  String get scoreLine => played ? '$hg - $ag' : '';

  factory MatchItem.fromJson(Map<String, dynamic> j) => MatchItem(
        slug: _s(j['slug']),
        date: _s(j['date']),
        time: _s(j['time']),
        leagueSlug: _s(j['league_slug']),
        league: _s(j['league']),
        homeAr: _s(j['home_ar']),
        awayAr: _s(j['away_ar']),
        status: _s(j['status']),
        live: _s(j['status']) == 'live',
        hg: _i(j['hg']),
        ag: _i(j['ag']),
        summary: _s(j['summary']),
        stats: _s(j['stats']),
        homeCrest: _crestOf(j['home_crest'], j['home_slug']),
        awayCrest: _crestOf(j['away_crest'], j['away_slug']),
        homeSlug: _s(j['home_slug']),
        awaySlug: _s(j['away_slug']),
        referee: _s(j['referee']),
        round: _s(j['round']),
        venue: _s(j['venue']),
      );
}

class StandingRow {
  StandingRow({
    required this.pos,
    required this.team,
    required this.teamSlug,
    required this.played,
    required this.w,
    required this.d,
    required this.l,
    required this.gf,
    required this.ga,
    required this.gd,
    required this.pts,
    required this.form,
    required this.zone,
    this.crest = '',
  });

  final int pos;
  final String team;
  final String teamSlug;
  final int played;
  final int w;
  final int d;
  final int l;
  final int gf;
  final int ga;
  final String gd;
  final int pts;
  final String form;
  final String zone;
  final String crest;

  factory StandingRow.fromJson(Map<String, dynamic> j) => StandingRow(
        pos: _i(j['pos']) ?? 0,
        team: _s(j['team']),
        teamSlug: _s(j['team_slug']),
        played: _i(j['played']) ?? 0,
        w: _i(j['w']) ?? 0,
        d: _i(j['d']) ?? 0,
        l: _i(j['l']) ?? 0,
        gf: _i(j['gf']) ?? 0,
        ga: _i(j['ga']) ?? 0,
        gd: _s(j['gd']),
        pts: _i(j['pts']) ?? 0,
        form: _s(j['form']),
        zone: _s(j['zone']),
        crest: _s(j['crest']),
      );
}

class LeagueData {
  LeagueData({
    required this.slug,
    required this.name,
    required this.table,
    required this.upcoming,
    required this.results,
  });

  final String slug;
  final String name;
  final List<StandingRow> table;
  final List<MatchItem> upcoming;
  final List<MatchItem> results;

  factory LeagueData.fromJson(Map<String, dynamic> j) => LeagueData(
        slug: _s(j['slug']),
        name: _s(j['name']),
        table: ((j['table'] as List?) ?? const [])
            .map((e) => StandingRow.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        upcoming: ((j['upcoming'] as List?) ?? const [])
            .map((e) => MatchItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        results: ((j['results'] as List?) ?? const [])
            .map((e) => MatchItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

class NewsItem {
  NewsItem({
    required this.id,
    required this.kicker,
    required this.title,
    required this.paragraphs,
    required this.sourceName,
    required this.sourceUrl,
    this.generated = true,
    this.hidden = false,
    this.createdAt = '',
  });

  final String id;
  final String kicker;
  final String title;
  final List<String> paragraphs;
  final String sourceName;
  final String sourceUrl;
  final bool generated;
  final bool hidden;
  final String createdAt;

  NewsItem copyWith({bool? hidden}) => NewsItem(
        id: id,
        kicker: kicker,
        title: title,
        paragraphs: paragraphs,
        sourceName: sourceName,
        sourceUrl: sourceUrl,
        generated: generated,
        hidden: hidden ?? this.hidden,
        createdAt: createdAt,
      );

  factory NewsItem.fromJson(Map<String, dynamic> j) => NewsItem(
        id: _s(j['id']),
        kicker: _s(j['kicker']),
        title: _s(j['title']),
        paragraphs: ((j['paragraphs'] as List?) ?? const []).map((e) => '$e').toList(),
        sourceName: _s(j['source_name']),
        sourceUrl: _s(j['source_url']),
      );

  /// خبر مكتوب من الأدمن (جدول news في سوبابيز).
  factory NewsItem.fromRow(Map<String, dynamic> j) {
    final body = _s(j['body']);
    return NewsItem(
      id: _s(j['id']),
      kicker: _s(j['created_at']).split('T').first,
      title: _s(j['title']),
      paragraphs: body
          .split(RegExp(r'\n\s*\n'))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList(),
      sourceName: 'لايف كورة',
      sourceUrl: '',
      generated: false,
      hidden: j['hidden'] == true,
      createdAt: _s(j['created_at']),
    );
  }
}

class LiveRow {
  LiveRow({
    required this.slug,
    required this.league,
    required this.date,
    required this.time,
    required this.teams,
    required this.watch,
  });

  final String slug;
  final String league;
  final String date;
  final String time;
  final String teams;
  final String watch;

  factory LiveRow.fromJson(Map<String, dynamic> j) => LiveRow(
        slug: _s(j['slug']),
        league: _s(j['league']),
        date: _s(j['date']),
        time: _s(j['time']),
        teams: _s(j['teams']),
        watch: _s(j['watch']),
      );
}

/// رابط مشاهدة رسمي لمباراة (جدول broadcasts).
class Broadcast {
  Broadcast({required this.slug, required this.channel, required this.url});

  final String slug;
  final String channel;
  final String url;

  factory Broadcast.fromRow(Map<String, dynamic> j) => Broadcast(
        slug: _s(j['slug']),
        channel: _s(j['channel']),
        url: _s(j['url']),
      );
}

/// إعدادات الموقع (جدول settings، صف واحد id='site').
class SiteSettings {
  SiteSettings({
    this.siteName = 'لايف كورة',
    this.tagline = '',
    this.contactLine = '',
    this.liveEnabled = true,
  });

  final String siteName;
  final String tagline;
  final String contactLine;
  final bool liveEnabled;

  factory SiteSettings.fromRow(Map<String, dynamic> j) {
    String pick(String k, String fallback) {
      final v = _s(j[k]).trim();
      return v.isEmpty ? fallback : v;
    }

    return SiteSettings(
      siteName: pick('site_name', 'لايف كورة'),
      tagline: pick('tagline', ''),
      contactLine: pick('contact_line', ''),
      liveEnabled: j['live_enabled'] != false,
    );
  }
}

/// لاعب في التشكيل: الاسم زي ما وصل من المصدر (لاتيني)، ورقم القميص.
class LineupPlayer {
  LineupPlayer({
    this.id = '',
    required this.name,
    required this.shirt,
    required this.captain,
    this.photo = '',
    this.x,
    this.y,
  });

  /// معرّف اللاعب عند المصدر. بيه بنربط أحداث المباراة (هدف، إنذار، تبديل)
  /// باللاعب على الملعب، مش بالاسم.
  final String id;

  final String name;
  final String shirt;
  final bool captain;

  /// صورة اللاعب لو المصدر بعتها. فاضية = بنرسم دايرة برقمه، مفيش صورة بديلة.
  final String photo;

  /// إحداثيات الملعب للأساسي: x من 0 عند مرمى فريقه لـ 1 عند مرمى الخصم،
  /// وy عرض الملعب من 0 لـ 1. البدلاء بيوصلوا من غير إحداثيات.
  final double? x;
  final double? y;

  bool get hasSpot => x != null && y != null;

  factory LineupPlayer.fromJson(Map<String, dynamic> j) => LineupPlayer(
        id: _s(j['id']),
        name: _s(j['name']),
        shirt: _s(j['shirt']),
        captain: j['captain'] == true,
        photo: _s(j['image']),
        x: _d(j['x']),
        y: _d(j['y']),
      );
}

/// تشكيل فريق واحد: الخطة، المدرب، الأساسيين، والبدلاء.
class LineupSide {
  LineupSide({
    required this.formation,
    required this.coach,
    required this.confirmed,
    required this.starters,
    required this.subs,
  });

  final String formation;
  final String coach;

  /// المصدر أكّد التشكيل ولا لأ. مش مؤكد = تشكيل متوقع، وده اللي بيظهر
  /// جنبه «متوقع» في صفحة المباراة.
  final bool confirmed;
  final List<LineupPlayer> starters;
  final List<LineupPlayer> subs;

  bool get predicted => !confirmed;
  bool get isEmpty => starters.isEmpty && subs.isEmpty;

  /// الرسم على الملعب يحتاج إحداثيات لكل أساسي. أي أساسي من غير إحداثيات =
  /// مفيش رسم، ونعرض القايمة بدالها.
  bool get hasPitch => starters.length >= 7 && starters.every((p) => p.hasSpot);

  factory LineupSide.fromJson(Map<String, dynamic> j) {
    List<LineupPlayer> players(String key) => ((j[key] as List?) ?? const [])
        .map((e) => LineupPlayer.fromJson(Map<String, dynamic>.from(e as Map)))
        .where((p) => p.name.isNotEmpty)
        .toList();
    return LineupSide(
      formation: _s(j['formation']),
      coach: _s(j['coach']),
      confirmed: j['confirmed'] == true,
      starters: players('starters'),
      subs: players('subs'),
    );
  }
}

/// تشكيل المباراة: الفريقين. مفيش تشكيل = مش موجودة خالص.
class Lineup {
  Lineup({required this.home, required this.away});

  final LineupSide home;
  final LineupSide away;

  bool get isEmpty => home.isEmpty && away.isEmpty;

  factory Lineup.fromJson(Map<String, dynamic> j) {
    Map<String, dynamic> side(String key) =>
        (j[key] is Map) ? Map<String, dynamic>.from(j[key] as Map) : <String, dynamic>{};
    return Lineup(
      home: LineupSide.fromJson(side('home')),
      away: LineupSide.fromJson(side('away')),
    );
  }
}

/// حدث واحد في المباراة: هدف، ركلة جزاء، هدف عكسي، إنذار، طرد، أو تبديل.
///
/// المعرّف بيربط الحدث باللاعب المرسوم على الملعب. مفيش حدث = مفيش ماركر،
/// ومفيش ماركر فاضي على لاعب ملوش حاجة.
class MatchEvent {
  MatchEvent({
    required this.type,
    required this.side,
    required this.minute,
    this.playerId = '',
    this.offId = '',
    this.onId = '',
    this.assistId = '',
    this.assistName = '',
  });

  /// goal أو penalty أو own أو yellow أو red أو sub.
  final String type;
  final String side;

  /// الدقيقة زي ما المصدر صاغها، زي «90+1». مش بنحسبها من جديد.
  final String minute;

  final String playerId;
  final String offId;
  final String onId;

  /// صانع الهدف: بيوصل من المصدر لما يكون موجود، وبيفضل فاضي لما يكون مش
  /// موجود. مفيش استنتاج ولا اسم بيتحسب من الدقيقة ولا من اللاعب اللي جنبه.
  final String assistId;
  final String assistName;

  bool get isGoal => type == 'goal' || type == 'penalty' || type == 'own';
  bool get isCard => type == 'yellow' || type == 'red';
  bool get isSub => type == 'sub';

  factory MatchEvent.fromJson(Map<String, dynamic> j) => MatchEvent(
        type: _s(j['t']),
        side: _s(j['side']),
        minute: _s(j['m']),
        playerId: _s(j['pid']),
        offId: _s(j['off']),
        onId: _s(j['on']),
        assistId: _s(j['as']),
        assistName: _s(j['an']),
      );
}

/// حالة المباراة الحقيقية دلوقتي، من live.json اللي الموقع بيحدثه كل خمس
/// دقايق. الملف المبني (data.json) بيقول المواعيد والتشكيلات، والملف ده بيقول
/// مين بيلعب دلوقتي والنتيجة.
class LiveState {
  const LiveState({required this.status, this.home, this.away});

  final String status;
  final int? home;
  final int? away;

  bool get inPlay => const {
        'IN_PLAY',
        'PAUSED',
        'EXTRA_TIME',
        'PENALTY_SHOOTOUT',
        'LIVE',
      }.contains(status.toUpperCase());

  bool get finished => status.toUpperCase() == 'FINISHED';

  factory LiveState.fromJson(Map<String, dynamic> j) {
    final score = j['score'];
    int? pick(String k) {
      final v = j[k] ?? (score is Map ? score[k] : null);
      if (v is int) return v;
      if (v is num) return v.toInt();
      if (v is String) return int.tryParse(v);
      return null;
    }

    return LiveState(
      status: _s(j['status']).toUpperCase(),
      home: pick('home'),
      away: pick('away'),
    );
  }
}

class AppData {
  AppData({
    required this.generatedAt,
    required this.today,
    required this.yesterday,
    required this.tomorrow,
    required this.recent,
    required this.live,
    required this.leagues,
    required this.news,
    required this.counts,
    required this.season,
    required this.source,
    this.lineups = const {},
    this.events = const {},
    this.days = const {},
    this.coverageFrom = '',
    this.coverageTo = '',
  });

  final String generatedAt;
  final List<MatchItem> today;
  final List<MatchItem> yesterday;
  final List<MatchItem> tomorrow;
  final List<MatchItem> recent;
  final List<LiveRow> live;
  final List<LeagueData> leagues;
  final List<NewsItem> news;
  final Map<String, int> counts;
  final String season;
  final String source;

  /// تشكيل كل مباراة عندها تشكيل: {'maritimo-sp-braga-2026-12-28': Lineup}.
  /// المباريات اللي مفيهاش تشكيل مش موجودة هنا، فالصفحة ما بتعرضش قسم فاضي.
  final Map<String, Lineup> lineups;

  /// بيركب الحالة الحية فوق البيانات المبنية: نفس المباريات، بحالة ونتيجة
  /// محدثة، وعلامة "مباشر" للعرض.
  AppData mergeLive(Map<String, LiveState> live) {
    if (live.isEmpty) return this;

    MatchItem one(MatchItem m) {
      final st = live[m.slug];
      if (st == null) return m;
      final playing = st.inPlay;
      return m.withLive(
        live: playing,
        status: playing ? 'live' : (st.finished ? 'done' : m.status),
        hg: st.home,
        ag: st.away,
      );
    }

    List<MatchItem> many(List<MatchItem> src) => src.map(one).toList();

    return AppData(
      generatedAt: generatedAt,
      today: many(today),
      yesterday: many(yesterday),
      tomorrow: many(tomorrow),
      recent: many(recent),
      live: liveRows(mergeList: live),
      leagues: leagues,
      news: news,
      counts: counts,
      season: season,
      source: source,
      lineups: lineups,
      events: events,
      days: {
        for (final e in days.entries) e.key: many(e.value),
      },
      coverageFrom: coverageFrom,
      coverageTo: coverageTo,
    );
  }

  /// صفوف الشريط المباشر، محسوبة من الحالة الحية مش من الملف المبني.
  List<LiveRow> liveRows({Map<String, LiveState> mergeList = const {}}) {
    final out = <LiveRow>[];
    final seen = <String>{};
    for (final list in [today, ...days.values]) {
      for (final m in list) {
        if (seen.contains(m.slug)) continue;
        final st = mergeList[m.slug];
        final playing = st?.inPlay ?? m.live;
        if (!playing) continue;
        seen.add(m.slug);
        out.add(LiveRow(
          slug: m.slug,
          league: m.league,
          date: m.date,
          time: m.time,
          teams: '${m.homeAr} × ${m.awayAr}',
          watch: '',
        ));
      }
    }
    return out;
  }

  Lineup? lineupFor(String slug) => lineups[slug];

  /// أحداث كل مباراة: {'maritimo-sp-braga-2026-12-28': [MatchEvent]}.
  /// مباراة من غير أحداث مش موجودة هنا، والملعب بيرسم زي ما هو.
  final Map<String, List<MatchEvent>> events;

  List<MatchEvent> eventsFor(String slug) => events[slug] ?? const <MatchEvent>[];

  /// كل يوم ومعاه مبارياته: {'2026-12-28': [...]}. التنقل بين الأيام بيقرا من
  /// هنا على طول، من غير أي طلب نت.
  final Map<String, List<MatchItem>> days;

  /// أول وآخر يوم عندنا بيانات ليه (بتوقيت القاهرة).
  final String coverageFrom;
  final String coverageTo;

  List<MatchItem> matchesOn(String iso) => days[iso] ?? const <MatchItem>[];

  bool get hasDays => days.isNotEmpty;

  /// اليوم داخل التغطية اللي عندنا ولا لأ.
  bool coversDay(String iso) {
    if (!hasDays) return false;
    if (coverageFrom.isNotEmpty && iso.compareTo(coverageFrom) < 0) return false;
    if (coverageTo.isNotEmpty && iso.compareTo(coverageTo) > 0) return false;
    return true;
  }

  MatchItem? matchBySlug(String slug) {
    for (final m in [...today, ...tomorrow, ...yesterday, ...recent]) {
      if (m.slug == slug) return m;
    }
    for (final l in leagues) {
      for (final m in [...l.upcoming, ...l.results]) {
        if (m.slug == slug) return m;
      }
    }
    return null;
  }

  factory AppData.fromJson(Map<String, dynamic> j) {
    List<MatchItem> list(String key) => ((j[key] as List?) ?? const [])
        .map((e) => MatchItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final countsRaw = (j['counts'] is Map) ? Map<String, dynamic>.from(j['counts'] as Map) : <String, dynamic>{};

    // خريطة الأيام. لو النسخة المحفوظة على الجهاز قديمة (مفيهاش days) بنبنيها
    // من الأقسام القديمة، عشان التنقل بين الأيام يشتغل قبل ما النت يرجع.
    final days = <String, List<MatchItem>>{};
    final rawDays = j['days'];
    if (rawDays is Map) {
      rawDays.forEach((key, value) {
        if (value is List) {
          final day = '$key';
          if (day.length == 10) {
            days[day] = value
                .map((e) => MatchItem.fromJson(Map<String, dynamic>.from(e as Map)))
                .toList();
          }
        }
      });
    }
    if (days.isEmpty) {
      void addAll(List<MatchItem> items) {
        for (final m in items) {
          if (m.date.length != 10) continue;
          (days[m.date] ??= <MatchItem>[]).add(m);
        }
      }

      addAll(list('today'));
      addAll(list('yesterday'));
      addAll(list('tomorrow'));
      addAll(list('recent'));
      for (final l in ((j['leagues'] as List?) ?? const [])) {
        final league = LeagueData.fromJson(Map<String, dynamic>.from(l as Map));
        addAll(league.upcoming);
        addAll(league.results);
      }
    }
    final coverageRaw = (j['coverage'] is Map) ? Map<String, dynamic>.from(j['coverage'] as Map) : const <String, dynamic>{};
    var coverageFrom = _s(coverageRaw['from']);
    var coverageTo = _s(coverageRaw['to']);
    if (days.isNotEmpty) {
      final keys = days.keys.toList()..sort();
      if (coverageFrom.isEmpty) coverageFrom = keys.first;
      if (coverageTo.isEmpty) coverageTo = keys.last;
    }

    return AppData(
      generatedAt: _s(j['generated_at']),
      today: list('today'),
      yesterday: list('yesterday'),
      tomorrow: list('tomorrow'),
      recent: list('recent'),
      live: ((j['live'] as List?) ?? const [])
          .map((e) => LiveRow.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      leagues: ((j['leagues'] as List?) ?? const [])
          .map((e) => LeagueData.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      news: ((j['news'] as List?) ?? const [])
          .map((e) => NewsItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      lineups: () {
        final raw = j['lineups'];
        final out = <String, Lineup>{};
        if (raw is Map) {
          raw.forEach((key, value) {
            if (value is Map) {
              final lineup = Lineup.fromJson(Map<String, dynamic>.from(value));
              if (!lineup.isEmpty) out['$key'] = lineup;
            }
          });
        }
        return out;
      }(),
      events: () {
        final raw = j['events'];
        final out = <String, List<MatchEvent>>{};
        if (raw is Map) {
          raw.forEach((key, value) {
            if (value is List) {
              final list = value
                  .whereType<Map>()
                  .map((e) => MatchEvent.fromJson(Map<String, dynamic>.from(e)))
                  .toList();
              if (list.isNotEmpty) out['$key'] = list;
            }
          });
        }
        return out;
      }(),
      counts: countsRaw.map((k, v) => MapEntry(k, _i(v) ?? 0)),
      season: _s(j['season']),
      source: _s(j['source']),
      days: days,
      coverageFrom: coverageFrom,
      coverageTo: coverageTo,
    );
  }
}
