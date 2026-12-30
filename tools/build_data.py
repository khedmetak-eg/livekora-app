#!/usr/bin/env python3
"""يبني data.json لتطبيق لايف كورة من بيانات الموقع نفسه.

المصدر الأساسي هو ملفات JSON اللي الموقع بينشرها تحت /data/ (نفس الأرقام
اللي الزائر بيشوفها). وكمان بنقرا نتائج الموسم من football-data.co.uk (نفس
مصدر الموقع) عشان التنقل بين الأيام يغطي الموسم مش آخر أسبوع بس.

الناتج فيه خريطة `days`: كل تاريخ (بتوقيت القاهرة) والمباريات اللي فيه،
عشان التطبيق يتنقل بين الأيام من غير أي طلب نت.

    python3 tools/build_data.py            # يكتب data/data.json و assets/data.json
"""
from __future__ import annotations

import csv
import datetime as dt
import io
import json
import os
import re
import sys
import unicodedata
import urllib.error
import urllib.request

BASE = os.environ.get("LK_BASE", "https://khedmetak-eg.github.io/livekora").rstrip("/")
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TIMEOUT = 30
CSV_BASE = "https://www.football-data.co.uk/mmz4281"

# كود الدوري على الموقع → كود الملف على football-data.co.uk
CSV_CODE = {
    "E0": "E0", "E1": "E1", "SP1": "SP1", "I1": "I1", "D1": "D1",
    "BL2": "D2", "F1": "F1", "P1": "P1", "N1": "N1", "T1": "T1",
}

# فرق الموقع مش لاقي لها اسم عربي (مش في جداول الدوريات اللي بنقراها) — بنكتبه هنا
# عشان قائمة عربية ما يطلعش فيها اسم لاتيني.
AR_FALLBACK = {
    "karlsruhe": "كارلسروه",
    "karlsruher sc": "كارلسروه",
    "darmstadt": "دارمشتات",
    "sv darmstadt 98": "دارمشتات",
    "heidenheim": "هايدنهايم",
    "1 fc heidenheim": "هايدنهايم",
    "hannover": "هانوفر",
    "hertha": "هرتا برلين",
}

NEWS_ART = re.compile(r'<article class="card card-pad news-item" id="([^"]+)">(.*?)</article>', re.S)


# ---------------------------------------------------------------- تعدد المصادر
# كل قيمة ليها مصدر واحد محدد، والباقي بيكمّل الناقص بس:
#   النتيجة والحالة : football-data (fd_scores) — أحدث وأدق، بيتكتب كل دقيقتين.
#   لو مش موجودة  : TheSportsDB (مفتاح مجاني) — نفس المباراة بمعرّفها.
#   التشكيل والأحداث: ملفات الموقع (مصدرها الأساسي) — مفيش بديل مجاني ليها،
#                    ولو مش موجودة مبنخترعش حاجة.
# الهدف إن القايمة وصفحة المباراة يقرأوا نفس القيمة، ومفيش رقمين لنفس الحاجة.

SB_URL = "https://kcflbapeptqeqfbpttcd.supabase.co"
SB_KEY = "sb_publishable_BMoO80qwoOzTt18sOSxB3w_zaXuZ_yX"
TSDB = "https://www.thesportsdb.com/api/v1/json/123"

LIVE_STATES = {"IN_PLAY", "PAUSED", "EXTRA_TIME", "PENALTY_SHOOTOUT"}
PLAYED_STATES = {"FINISHED", "AWARDED"}


def _norm_name(value: str) -> str:
    s = unicodedata.normalize("NFD", str(value or ""))
    s = "".join(c for c in s if unicodedata.category(c) != "Mn")
    s = re.sub(r"\b(fc|sc|ac|cd|cf|club|de|do|da|the)\b", " ", s.lower())
    return re.sub(r"[^a-z0-9]+", " ", s).strip()


def _same_team(a: str, b: str) -> bool:
    x, y = _norm_name(a), _norm_name(b)
    if not x or not y:
        return False
    return x == y or x.startswith(y) or y.startswith(x) or x in y or y in x


def _fd_scores() -> dict:
    """نتائج football-data من جدول fd_scores العام."""
    try:
        req = urllib.request.Request(
            f"{SB_URL}/rest/v1/fd_scores?select=slug,status,home,away,utc_date",
            headers={"apikey": SB_KEY, "authorization": f"Bearer {SB_KEY}"},
        )
        with urllib.request.urlopen(req, timeout=TIMEOUT) as r:
            rows = json.loads(r.read().decode("utf-8"))
        return {row["slug"]: row for row in rows if row.get("slug")}
    except Exception as exc:  # noqa: BLE001
        print(f"fd_scores: {exc}", file=sys.stderr)
        return {}


_TSDB_DEAD = False


def _tsdb_day(day_iso: str) -> list:
    """يوم واحد من TheSportsDB. مفتاح مجاني بحد طلبات، فبنسأل عن أيام قريبة
    بس، وأول ما يرجع 429 بنبطّل نسأل خالص في التشغيلة دي."""
    global _TSDB_DEAD
    if _TSDB_DEAD or not day_iso:
        return []
    try:
        data = fetch_json(f"{TSDB}/eventsday.php?d={day_iso}&s=Soccer") or {}
        return data.get("events") or []
    except Exception as exc:  # noqa: BLE001
        if "429" in str(exc):
            _TSDB_DEAD = True
        print(f"tsdb {day_iso}: {exc}", file=sys.stderr)
        return []


def resolve_sources(matches: list[dict]) -> dict:
    """بيركّب المصادر على المباريات ويرجّع عدّاد لكل مصدر."""
    fd = _fd_scores()
    tsdb_by_day: dict[str, list] = {}
    # أيام قليلة حول النهاردة بس: المفتاح المجاني مابيتحملش أكتر من كده.
    today = dt.date.today()
    near = {(today + dt.timedelta(days=n)).isoformat() for n in (-2, -1, 0, 1)}
    counts = {"fd": 0, "tsdb": 0, "site": 0, "none": 0}

    for m in matches:
        slug = m.get("slug", "")
        if not slug:
            continue
        resolved = None
        row = fd.get(slug)
        if row and (row.get("home") is not None or row.get("status")):
            status = str(row.get("status") or "").upper()
            if row.get("home") is not None and row.get("away") is not None:
                resolved = ("fd", row.get("home"), row.get("away"), status)
        if resolved is None:
            day = m.get("date", "")
            if day not in near:
                continue
            if day not in tsdb_by_day:
                tsdb_by_day[day] = _tsdb_day(day) if day else []
            for ev in tsdb_by_day.get(day, []):
                if ev and _same_team(ev.get("strHomeTeam", ""), m.get("home_en", "")) and \
                   _same_team(ev.get("strAwayTeam", ""), m.get("away_en", "")):
                    hs, as_ = ev.get("intHomeScore"), ev.get("intAwayScore")
                    if hs not in (None, "") and as_ not in (None, ""):
                        resolved = ("tsdb", int(hs), int(as_), str(ev.get("strStatus") or "").upper())
                    break

        if resolved:
            src, hs, as_, status = resolved
            counts[src] += 1
            m["hg"], m["ag"] = hs, as_
            if status in LIVE_STATES or status in {"1H", "2H", "HT", "ET", "P", "LIVE"}:
                m["status"] = "live"
            elif status in PLAYED_STATES or status in {"FT", "AET", "PEN", "MATCH FINISHED"}:
                m["status"] = "done"
            elif m.get("hg") is not None:
                m["status"] = "done"
        else:
            counts["site"] += 1
    return counts


# ---------------------------------------------------------------- الشبكة

def fetch(path: str, timeout: int = TIMEOUT) -> str:
    url = path if path.startswith("http") else BASE + path
    req = urllib.request.Request(url, headers={"User-Agent": "livekora-app-data/1.1"})
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return r.read().decode("utf-8", "replace")


def fetch_json(path: str):
    try:
        return json.loads(fetch(path))
    except Exception as exc:  # noqa: BLE001
        print(f"json {path}: {exc}", file=sys.stderr)
        return None


# ---------------------------------------------------------------- الدوري المصري
# 365scores: واجهة موقعهم نفسها، مجانية من غير مفتاح. بتغطي الدوري المصري
# (المسابقة 552) بالتشكيل والإحداثيات والأحداث والترتيب وصور اللاعبين.
# الأسماء عربية بـ langId=27، والسلَغ من nameForURL.
SCORES365 = "https://webws.365scores.com/web"
EG_COMP = "552"
EG_LEAGUE = "الدوري المصري"
EG_LEAGUE_SLUG = "egyptian-premier-league"


def _s365(path: str):
    req = urllib.request.Request(
        f"{SCORES365}{path}",
        headers={"User-Agent": "Mozilla/5.0", "Referer": "https://www.365scores.com/"},
    )
    with urllib.request.urlopen(req, timeout=TIMEOUT) as r:
        return json.loads(r.read().decode("utf-8", "replace"))


def _eg_games(start_iso: str, end_iso: str) -> list[dict]:
    def dmy(value: str) -> str:
        y, m, d = value.split("-")
        return f"{d}/{m}/{y}"
    try:
        data = _s365(
            f"/games/?appTypeId=5&langId=27&timezoneName=Africa/Cairo"
            f"&competitions={EG_COMP}&startDate={dmy(start_iso)}&endDate={dmy(end_iso)}"
        )
        return data.get("games") or []
    except Exception as exc:  # noqa: BLE001
        print(f"365 games: {exc}", file=sys.stderr)
        return []


def _eg_detail(game_id) -> dict:
    try:
        return (_s365(f"/game/?gameId={game_id}&appTypeId=5&langId=27&timezoneName=Africa/Cairo") or {}).get("game") or {}
    except Exception as exc:  # noqa: BLE001
        print(f"365 game {game_id}: {exc}", file=sys.stderr)
        return {}


def _eg_photo(athlete_id, version) -> str:
    if not athlete_id:
        return ""
    return (
        "https://imagecache.365scores.com/image/upload/f_png,w_160,h_160,c_limit/"
        f"v{version or 1}/Athletes/{athlete_id}.png"
    )


def _eg_crest(comp: dict) -> str:
    cid = comp.get("id")
    if not cid:
        return ""
    return (
        "https://imagecache.365scores.com/image/upload/f_png,w_44/"
        f"v{comp.get('imageVersion') or 1}/Competitors/{cid}.png"
    )


def _eg_status(group) -> str:
    """مجموعة الحالة عند المصدر: 4 انتهت، 3 بتحصل دلوقتي، 2 لسه، 1 مؤجلة."""
    try:
        g = int(group)
    except (TypeError, ValueError):
        return "upcoming"
    if g == 4:
        return "done"
    if g == 3:
        return "live"
    return "upcoming"


def _eg_side(detail: dict, key: str) -> dict:
    comp = detail.get(key) or {}
    lineup = comp.get("lineups") or {}
    members = detail.get("members") or []
    by_id = {m.get("id"): m for m in members if m.get("id") is not None}
    players = lineup.get("members") or []

    starters, subs = [], []
    for pl in players:
        info = by_id.get(pl.get("id")) or {}
        pos = (pl.get("position") or {}).get("name") or ""
        shirt = info.get("jerseyNumber")
        spot = pl.get("yardFormation") or {}
        row = {
            "id": str(pl.get("id") or ""),
            "name": info.get("name") or "",
            # القميص -1 معناها مش معروف، مش رقم حقيقي.
            "shirt": str(shirt) if isinstance(shirt, (int, float)) and shirt >= 0 else "",
            "captain": bool(pl.get("isCaptain")),
            "image": _eg_photo(info.get("athleteId"), info.get("imageVersion")),
            "position": pos,
        }
        if int(pl.get("status") or 0) == 1:
            side_pct = spot.get("fieldSide")
            line = spot.get("fieldLine")
            if side_pct is not None and line is not None:
                row["x"] = round(float(line) / 100.0, 3)
                row["y"] = round(float(side_pct) / 100.0, 3)
            starters.append(row)
        else:
            subs.append(row)

    return {
        "formation": lineup.get("formation") or "",
        "coach": "",
        "confirmed": str(lineup.get("status") or "").lower() in ("confirmed", "مؤكد"),
        "starters": starters,
        "subs": subs,
    }


def _eg_events(detail: dict) -> list[dict]:
    """أحداث المباراة بمفاتيح التطبيق نفسها (t / side / m / pid)، زي ملف الموقع.

    المصدر بيسمّي التبديل بالإنجليزي («Substitution») والهدف بـ«هدف» مع
    subTypeId: 1 هدف ميداني، 2 هدف ذاتي، 3 ركلة جزاء. بنعتمد على الرقم مش على
    الاسم، عشان الاسم بيتغير مع لغة الطلب.

    الهدف العكسي: المصدر بيحط competitorId للفريق اللي استفاد واللاعب من الفريق
    التاني — بنقلبها عشان الماركر يقع على اللاعب اللي دخّلها في مرماه.

    صانع الهدف: المصدر بيحط اللاعب اللي صنع في extraPlayers على الأهداف
    الميدانية بس (مش الجزاء ولا العكسي، ومش دايمًا موجود). لو مش موجود بنسيب
    السطر فاضي — مفيش صانع مخترع ولا استنتاج من حد تاني.
    """
    home_id = (detail.get("homeCompetitor") or {}).get("id")
    members = {str(m.get("id")): m for m in (detail.get("members") or [])}
    out = []
    for ev in detail.get("events") or []:
        et = ev.get("eventType") or {}
        name = str(et.get("name") or "").strip()
        sub_id = et.get("subTypeId")
        side = "home" if ev.get("competitorId") == home_id else "away"
        minute = str(ev.get("gameTimeDisplay") or "").strip()
        extra = [str(x) for x in (ev.get("extraPlayers") or [])]

        # التبديل: اللاعب اللي خارج، واللي داخل في extraPlayers.
        if name.lower() == "substitution":
            off = str(ev.get("playerId") or "")
            on = extra[0] if extra else ""
            if not off and not on:
                continue
            out.append({"t": "sub", "side": side, "m": minute, "off": off, "on": on})
            continue

        if name == "هدف":
            kind = {2: "own", 3: "penalty"}.get(sub_id, "goal")
        elif "صفراء" in name:
            kind = "yellow"
        elif "حمراء" in name:
            kind = "red"
        else:
            continue

        player = str(ev.get("playerId") or "")
        if not player:
            continue
        if kind == "own":
            side = "away" if side == "home" else "home"
        row = {"t": kind, "side": side, "m": minute, "pid": player}
        if kind == "goal" and extra and extra[0] != player:
            assist = str((members.get(extra[0]) or {}).get("name") or "").strip()
            if assist:
                row["as"] = extra[0]
                row["an"] = assist
        out.append(row)
    return out


def egypt_bundle(days_iso: list[str]) -> dict:
    """مباريات الدوري المصري في المدى المطلوب، بالتشكيل والأحداث والترتيب."""
    out = {"days": {}, "lineups": {}, "events": {}, "league": None}
    if not days_iso:
        return out
    games = _eg_games(min(days_iso), max(days_iso))
    for g in games:
        home, away = g.get("homeCompetitor") or {}, g.get("awayCompetitor") or {}
        slug = f"{home.get('nameForURL','')}-{away.get('nameForURL','')}-{str(g.get('startTime') or '')[:10]}"
        if slug.startswith("-") or "-" == slug[0]:
            continue
        day = str(g.get("startTime") or "")[:10]
        status = _eg_status(g.get("statusGroup"))
        hs, as_ = home.get("score"), away.get("score")
        row = {
            "slug": slug,
            "date": day,
            # المصدر بيحط 00:00 لما الوقت لسه مش محدد؛ بنسيبه فاضي بدل نص الليل.
            "time": ("" if str(g.get("startTime") or "")[11:16] in ("00:00", "") else str(g.get("startTime") or "")[11:16]),
            "league_slug": EG_LEAGUE_SLUG,
            "league": EG_LEAGUE,
            "home_ar": home.get("name") or "",
            "away_ar": away.get("name") or "",
            "home_slug": home.get("nameForURL") or "",
            "away_slug": away.get("nameForURL") or "",
            "home_crest": _eg_crest(home),
            "away_crest": _eg_crest(away),
            "status": status,
            # المصدر بيحط -1 لما لسه مفيش نتيجة، مش صفر.
            "hg": int(hs) if isinstance(hs, (int, float)) and hs >= 0 else None,
            "ag": int(as_) if isinstance(as_, (int, float)) and as_ >= 0 else None,
            "summary": "",
            "stats": "",
            "referee": "",
            "round": str(g.get("roundName") or ""),
            "venue": "",
            "home_en": home.get("name") or "",
            "away_en": away.get("name") or "",
        }
        out["days"].setdefault(day, []).append(row)

        if g.get("hasLineups"):
            detail = _eg_detail(g.get("id"))
            if detail:
                home_side = _eg_side(detail, "homeCompetitor")
                away_side = _eg_side(detail, "awayCompetitor")
                if home_side["starters"] or away_side["starters"]:
                    out["lineups"][slug] = {"home": home_side, "away": away_side}
                events = _eg_events(detail)
                if events:
                    out["events"][slug] = events

    # الترتيب
    try:
        st = _s365(f"/standings/?competitions={EG_COMP}&live=false&langId=27&timezoneName=Africa/Cairo")
        rows = ((st.get("standings") or [{}])[0] or {}).get("rows") or []
        table = []
        for r in rows:
            comp = r.get("competitor") or {}
            table.append({
                "rank": r.get("position") or r.get("rank"),
                "team": comp.get("name") or "",
                "slug": comp.get("nameForURL") or "",
                "played": r.get("gamePlayed"),
                "won": r.get("gamesWon"),
                "drawn": r.get("gamesEven"),
                "lost": r.get("gamesLost"),
                "gf": r.get("for"),
                "ga": r.get("against"),
                "points": int(r["points"]) if isinstance(r.get("points"), float) else r.get("points"),
            })
        out["league"] = {
            "slug": EG_LEAGUE_SLUG,
            "name": EG_LEAGUE,
            "table": table,
            "upcoming": [],
            "results": [],
        }
    except Exception as exc:  # noqa: BLE001
        print(f"365 standings: {exc}", file=sys.stderr)
    return out


# ---------------------------------------------------------------- تواريخ القاهرة

def _last_weekday(year: int, month: int, weekday: int) -> dt.date:
    """آخر يوم في الشهر بيوافق weekday (0=الاتنين ... 4=الجمعة)."""
    if month == 12:
        nxt = dt.date(year + 1, 1, 1)
    else:
        nxt = dt.date(year, month + 1, 1)
    day = nxt - dt.timedelta(days=1)
    while day.weekday() != weekday:
        day -= dt.timedelta(days=1)
    return day


def cairo_offset(moment: dt.datetime) -> dt.timedelta:
    """فرق القاهرة عن UTC: +3 في التوقيت الصيفي المصري (آخر جمعة أبريل →
    آخر خميس أكتوبر)، و+2 باقي السنة."""
    year = moment.year
    start = dt.datetime.combine(_last_weekday(year, 4, 4), dt.time(0, 0))
    end = dt.datetime.combine(_last_weekday(year, 10, 3) + dt.timedelta(days=1), dt.time(0, 0))
    naive = moment.replace(tzinfo=None)
    return dt.timedelta(hours=3 if start <= naive < end else 2)


def cairo_now() -> dt.datetime:
    return dt.datetime.now(dt.timezone.utc).replace(tzinfo=None) + cairo_offset(
        dt.datetime.now(dt.timezone.utc).replace(tzinfo=None)
    )


def iso(day: dt.date) -> str:
    return day.isoformat()


# ---------------------------------------------------------------- أدوات نصية

def clean(s: str) -> str:
    s = re.sub(r"<[^>]+>", "", s or "")
    for a, b in (("&nbsp;", " "), ("&amp;", "&"), ("&quot;", '"'), ("&#39;", "'")):
        s = s.replace(a, b)
    return re.sub(r"\s+", " ", s).strip()


def norm(s: str) -> str:
    s = unicodedata.normalize("NFKD", s or "").encode("ascii", "ignore").decode().lower()
    return re.sub(r"[^a-z0-9]+", " ", s).strip()


_AR = re.compile(r"[\u0600-\u06FF]")


def _ar_name(site_ar, english: str) -> str:
    """اسم عربي للفريق: من الموقع، وإلا من جدول الأسماء اللي تحت، وإلا الإنجليزي."""
    if site_ar and _AR.search(site_ar):
        return site_ar
    return AR_FALLBACK.get(norm(english), english)


# ملف المباريات عند الموقع بيستخدم سلَغ مختلف عن جدول الترتيب لنفس النادي
# (barca مقابل barcelona، atleti مقابل ath-madrid...). جدول الترتيب هو اللي
# فيه الاسم العربي، فبنوصل السلَغين هنا بدل ما نكتب ترجمة بايدينا. السلَغ
# نفسه مش بيتغير لأنه مفتاح توبيك الإشعارات.
SLUG_ALIAS = {
    "barca": "barcelona",
    "atleti": "ath-madrid",
    "espanyol": "espanol",
    "rayo-vallecano": "vallecano",
    "angers-sco": "angers",
    "stade-rennais": "rennes",
    "venezia-fc": "venezia",
}


def _team_ar(team: dict, index: dict[str, dict]) -> str:
    """الاسم العربي لفريق من ملف المباريات: من جدول الترتيب بالأساس.

    ملف المباريات بيكتب الاسم اللاتيني في name_ar لما مصدره ملوش اسم عربي،
    فبنروح لجدول الترتيب (نفس المصدر) وناخد الاسم العربي من هناك.
    """
    slug = str(team.get("slug") or "")
    raw = str(team.get("name_ar") or "")
    if raw and _AR.search(raw):
        return raw
    for key in (slug, SLUG_ALIAS.get(slug, "")):
        if not key:
            continue
        row = index.get(key) or {}
        name = str(row.get("name_ar") or "")
        if name and _AR.search(name):
            return name
    return _ar_name(raw, str(team.get("name") or ""))


def slugify(name: str) -> str:
    s = (name or "").lower().replace("'", "").replace("\u2019", "").replace(".", "")
    s = re.sub(r"[^a-z0-9]+", "-", s)
    return s.strip("-")


# ---------------------------------------------------------------- الموقع

def build_team_index(leagues: list[dict]) -> dict[str, dict]:
    """سلَغ الفريق → الاسم الإنجليزي والعربي والشعار، من جداول الدوريات."""
    teams: dict[str, dict] = {}
    for lg in leagues:
        data = fetch_json(f"/data/standings/{lg['slug']}.json")
        if not data:
            continue
        for row in data.get("table", []):
            t = row.get("team") or {}
            slug = t.get("slug") or slugify(t.get("name", ""))
            if not slug:
                continue
            teams[slug] = {
                "name": t.get("name", ""),
                "name_ar": t.get("name_ar", "") or t.get("name", ""),
                "crest": t.get("crest") or "",
            }
    return teams


def name_resolver(teams: dict[str, dict]) -> "callable":
    """بيرجع دالة بتحول اسم إنجليزي من ملفات football-data.co.uk لسلَغ الموقع."""
    idx: dict[str, str] = {}

    def add(key: str, slug: str) -> None:
        k = norm(key)
        if k:
            idx.setdefault(k, slug)

    for slug, t in teams.items():
        add(t.get("name", ""), slug)
        add(slug.replace("-", " "), slug)
        parts = norm(t.get("name", "")).split()
        if len(parts) > 1:
            add(parts[-1], slug)

    fd = fetch_json("/data/fd.json") or {}
    for english, slug in (fd.get("names") or {}).items():
        add(english, slug)
    for slug, t in (fd.get("teams") or {}).items():
        add(t.get("apiName", ""), slug)
        add(t.get("short", ""), slug)

    def resolve(english: str) -> str:
        key = norm(english)
        if not key:
            return ""
        if key in idx:
            return idx[key]
        pattern = re.compile(r"(^| )" + re.escape(key) + r"( |$)")
        for alias, slug in idx.items():
            if pattern.search(alias):
                return slug
        return slugify(english)

    return resolve


def parse_standings(lg: dict) -> list[dict]:
    data = fetch_json(f"/data/standings/{lg['slug']}.json")
    if not data:
        return []
    rows = []
    for row in data.get("table", []):
        t = row.get("team") or {}
        gd = row.get("goal_diff")
        rows.append({
            "pos": row.get("rank", len(rows) + 1),
            "name_en": t.get("name", ""),
            "team": t.get("name_ar", "") or t.get("name", ""),
            "team_slug": t.get("slug", ""),
            "zone": row.get("zone", "") or "",
            "played": row.get("played", 0) or 0,
            "w": row.get("won", 0) or 0,
            "d": row.get("drawn", 0) or 0,
            "l": row.get("lost", 0) or 0,
            "gf": row.get("goals_for", 0) or 0,
            "ga": row.get("goals_against", 0) or 0,
            "gd": f"+{gd}" if isinstance(gd, int) and gd > 0 else f"{gd if gd is not None else ''}",
            "pts": row.get("points", 0) or 0,
            "form": "".join(str(x).upper()[:1] for x in (row.get("form") or [])),
            "crest": t.get("crest") or "",
        })
    return rows


_VENUES_CACHE: dict[str, str] | None = None


def venues_map() -> dict[str, str]:
    """ملعب كل نادي من ملف الموقع (ويكيداتا): club slug → الملعب."""
    global _VENUES_CACHE
    if _VENUES_CACHE is None:
        data = fetch_json("/data/venues-wikidata.json") or {}
        _VENUES_CACHE = {str(k): str(v) for k, v in (data.get("venues") or {}).items() if v}
    return _VENUES_CACHE


def match_detail(slug: str) -> dict:
    """ملف المباراة على الموقع: الحكم، الجولة، الملعب، القناة."""
    if not slug:
        return {}
    data = fetch_json(f"/data/matches/{slug}.json") or {}
    return data if isinstance(data, dict) else {}


def lineups() -> dict[str, dict]:
    """تشكيل كل مباراة من ملف الموقع، مفتاحه سلَغ المباراة.

    بناخد اللي التطبيق بيعرضه بس: الخطة، المدرب، تأكيد التشكيل، الأساسيين
    والبدلاء. مفيش مباراة عندها تشكيل = مش موجودة في الخريطة خالص، عشان
    التطبيق ما يعرضش قسم فاضي.
    """
    data = fetch_json("/data/lineups.json") or {}
    out: dict[str, dict] = {}
    for slug, item in (data.get("matches") or {}).items():
        if not isinstance(item, dict):
            continue
        sides: dict[str, dict] = {}
        for side in ("home", "away"):
            raw = item.get(side) or {}
            if not isinstance(raw, dict):
                continue
            starters = [p for p in (_lineup_player(x) for x in (raw.get("starters") or [])) if p["name"]]
            subs = [p for p in (_lineup_player(x) for x in (raw.get("subs") or [])) if p["name"]]
            if not starters and not subs:
                continue
            sides[side] = {
                "formation": (raw.get("formation") or "").strip(),
                "coach": (raw.get("coach") or "").strip(),
                "confirmed": raw.get("confirmed") is True,
                "lineup_type": (raw.get("lineup_type") or "").strip(),
                "starters": starters,
                "subs": subs,
            }
        if sides:
            out[str(slug)] = sides
    return out


def match_events() -> dict[str, list[dict]]:
    """أحداث كل مباراة: أهداف، إنذارات، وتبديلات — مربوطة بمعرّف اللاعب.

    الملف بيغطي نافذة أوسع من التشكيلات، فمعظم المباريات هنا مفيهاش تشكيل.
    بنخزّن الحدث بمعرّف اللاعب بس، والاسم والصورة بييجوا من التشكيل وقت
    الرسم، فمفيش ماركر على لاعب مش مرسوم على الملعب.

    الهدف العكسي: الملف بيحط side للفريق اللي اتحسبله الهدف، واللاعب بتاع
    الفريق التاني. بنقلبها هنا عشان الماركر يقع على اللاعب اللي دخّلها في
    مرماه، مش على الفريق اللي استفاد.

    الدقيقة بناخدها زي ما هي مصيغة (display_minute) ومش بنعيد حسابها، عشان
    «90+1» تفضل زي ما المصدر كتبها.
    """
    data = fetch_json("/data/match-events.json") or {}
    out: dict[str, list[dict]] = {}
    for slug, match in (data.get("matches") or {}).items():
        events: list[dict] = []
        for e in (match.get("events") or []):
            if not isinstance(e, dict):
                continue
            kind = str(e.get("type") or "")
            side = "home" if e.get("side") == "home" else "away"
            minute = str(e.get("display_minute") or e.get("minute") or "").strip()
            if kind == "substitution":
                off = str((e.get("off") or {}).get("id") or "")
                on = str((e.get("on") or {}).get("id") or "")
                if not off and not on:
                    continue
                events.append({
                    "t": "sub",
                    "side": side,
                    "m": minute,
                    "off": off,
                    "on": on,
                })
                continue
            player = str((e.get("player") or {}).get("id") or "")
            if not player:
                continue
            if kind == "own_goal":
                side = "away" if side == "home" else "home"
                kind = "own"
            elif kind not in ("goal", "penalty", "yellow", "red"):
                continue
            events.append({"t": kind, "side": side, "m": minute, "pid": player})
        if events:
            out[str(slug)] = events
    return out


def _image_url(raw) -> str:
    """رابط صورة اللاعب كامل، حتى لو الموقع بعته نسبي.

    الصورة ممكن تيجي من نفس أصل الموقع (/livekora-app/players/...) أو من
    مصدر تاني. Flutter web بيرسم الصور بس لما تكون من نفس الأصل، فبنكمل
    النسبي على أصل الموقع قبل ما يوصل للتطبيق.
    """
    u = str(raw or "").strip()
    if not u:
        return ""
    if u.startswith("//"):
        return "https:" + u
    if u.startswith("/"):
        return "https://khedmetak-eg.github.io" + u
    if u.startswith(("http://", "https://")):
        return u
    return "https://khedmetak-eg.github.io/" + u.lstrip("./")


def _lineup_player(raw) -> dict:
    """لاعب واحد: الاسم زي ما وصل، رقم القميص، الكابتن، وإحداثيات الملعب.

    الإحداثيات بتيجي من الموقع لكل أساسي: x من 0 عند مرمى فريقه لـ 1 عند
    مرمى الخصم، وy من 0 لـ 1 عرض الملعب. البدلاء بيوصلوا 0/0، وده مش مركز
    على الملعب، فبنخزنه فاضي عشان الرسم يقع على القايمة بدل ما يرسم غلط.
    """
    if not isinstance(raw, dict):
        return {"name": "", "shirt": "", "captain": False}
    x, y = raw.get("x"), raw.get("y")
    on_pitch = False
    try:
        xf, yf = float(x), float(y)
        on_pitch = not (abs(xf) < 1e-6 and abs(yf) < 1e-6)
    except (TypeError, ValueError):
        on_pitch = False
    return {
        "id": str(raw.get("id") or "").strip(),
        "name": str(raw.get("name") or "").strip(),
        "shirt": "" if raw.get("shirt") in (None, "") else str(raw.get("shirt")).strip(),
        "captain": raw.get("captain") is True,
        "image": _image_url(raw.get("image_url") or raw.get("photo")),
        "x": round(float(x), 3) if on_pitch else None,
        "y": round(float(y), 3) if on_pitch else None,
    }


def fixture_matches(index: dict[str, dict] | None = None) -> list[dict]:
    """المباريات من ملف الموقع: النتائج القريبة والمباريات الجاية."""
    index = index or {}
    data = fetch_json("/data/fixtures.json") or {}
    out = []
    for day in data.get("days") or []:
        for m in day.get("matches") or []:
            home = m.get("home") or {}
            away = m.get("away") or {}
            score = m.get("score") or {}
            hg, ag = score.get("home"), score.get("away")
            status = (m.get("status") or "").lower()
            slug = m.get("slug") or ""
            home_slug = home.get("slug") or slugify(home.get("name", ""))
            detail = match_detail(slug)
            matchday = detail.get("matchday")
            venue = (detail.get("venue") or "").strip() or venues_map().get(home_slug, "")
            out.append({
                "slug": m.get("slug") or "",
                "date": m.get("date") or day.get("date") or "",
                "time": m.get("kickoff") or "",
                "league_slug": m.get("league_slug") or "",
                "league": m.get("league_name") or "",
                "home_ar": _team_ar(home, index),
                "away_ar": _team_ar(away, index),
                "home_slug": home.get("slug") or slugify(home.get("name", "")),
                "away_slug": away.get("slug") or slugify(away.get("name", "")),
                "home_en": home.get("name") or "",
                "away_en": away.get("name") or "",
                "status": "done" if hg is not None else ("today" if status == "today" else "upcoming"),
                "hg": hg,
                "ag": ag,
                # الحكم والجولة والملعب من ملف المباراة نفسه، والملعب بديل من ملف
                # ملاعب الأندية لو ملف المباراة مفيهوش. مفيش قيمة = مفتاح فاضي.
                "referee": (detail.get("referee") or "").strip(),
                "round": "" if matchday in (None, "") else str(matchday),
                "venue": venue,
            })
    return out


# ---------------------------------------------------------------- نتائج الموسم

def season_csv_matches(leagues: list[dict], teams: dict[str, dict], season: str) -> list[dict]:
    """نتائج الموسم من football-data.co.uk — بتغطي من أول الموسم لحد آخر جولة."""
    start_year = 2000 + int(season.split("/")[0][-2:]) if "/" in season else None
    if not start_year:
        return []
    code_season = f"{start_year % 100:02d}{(start_year + 1) % 100:02d}"
    resolve = name_resolver(teams)
    out: list[dict] = []

    for lg in leagues:
        csv_code = CSV_CODE.get(lg.get("id", ""))
        if not csv_code:
            continue
        url = f"{CSV_BASE}/{code_season}/{csv_code}.csv"
        try:
            raw = fetch(url, timeout=45)
        except Exception as exc:  # noqa: BLE001
            print(f"csv {csv_code}: {exc}", file=sys.stderr)
            continue
        for row in csv.DictReader(io.StringIO(raw)):
            date_raw = (row.get("Date") or "").strip()
            m = re.match(r"^(\d{1,2})/(\d{1,2})/(\d{4})$", date_raw)
            if not m:
                continue
            day, month, year = (int(x) for x in m.groups())
            try:
                date = dt.date(year, month, day).isoformat()
            except ValueError:
                continue
            home_en = (row.get("HomeTeam") or "").strip()
            away_en = (row.get("AwayTeam") or "").strip()
            if not home_en or not away_en:
                continue
            home_slug = resolve(home_en)
            away_slug = resolve(away_en)
            home = teams.get(home_slug) or {}
            away = teams.get(away_slug) or {}
            hg = row.get("FTHG", "")
            ag = row.get("FTAG", "")
            played = hg not in ("", None) and ag not in ("", None)
            out.append({
                "slug": f"{home_slug}-{away_slug}-{date}" if home_slug and away_slug else "",
                "date": date,
                "time": "",
                "league_slug": lg.get("slug", ""),
                "league": lg.get("name_ar", ""),
                "home_ar": _ar_name(home.get("name_ar"), home_en),
                "away_ar": _ar_name(away.get("name_ar"), away_en),
                "home_slug": home_slug,
                "away_slug": away_slug,
                "status": "done" if played else "upcoming",
                "hg": int(hg) if played and str(hg).isdigit() else None,
                "ag": int(ag) if played and str(ag).isdigit() else None,
            })
    return out


# ---------------------------------------------------------------- الأخبار

def parse_news(html: str) -> list[dict]:
    items = []
    for m in NEWS_ART.finditer(html):
        ident, body = m.groups()
        kicker = re.search(r'class="news-kicker">([^<]*)<', body)
        title = re.search(r'class="news-title">([^<]*)<', body)
        body_m = re.search(r'<div class="news-body">(.*?)</div>\s*<div class="news-source"', body, re.S)
        src = re.search(r'class="news-source">(.*?)</div>', body, re.S)
        source_name, source_url = "", ""
        if src:
            a = re.search(r'<a href="([^"]+)"[^>]*>([^<]+)</a>', src.group(1))
            if a:
                source_url, source_name = a.group(1), clean(a.group(2))
        paragraphs = []
        if body_m:
            for chunk in re.split(r"</p>", body_m.group(1)):
                if "<li>" in chunk:
                    head = re.sub(r"<ul>.*", "", chunk, flags=re.S)
                    if clean(head):
                        paragraphs.append(clean(head))
                    for li in re.findall(r"<li>(.*?)</li>", chunk, re.S):
                        paragraphs.append("• " + clean(li))
                elif clean(chunk):
                    paragraphs.append(clean(chunk))
        items.append({
            "id": ident,
            "kicker": clean(kicker.group(1)) if kicker else "",
            "title": clean(title.group(1)) if title else "",
            "paragraphs": paragraphs,
            "source_name": source_name,
            "source_url": source_url,
        })
    return items


# ---------------------------------------------------------------- التجميع

def main() -> int:
    today = cairo_now().date()
    today_iso = iso(today)

    leagues_meta = (fetch_json("/data/leagues.json") or {}).get("leagues") or []
    season = (fetch_json("/data/leagues.json") or {}).get("season") or "2026/27"

    teams = build_team_index(leagues_meta)
    site_matches = fixture_matches(teams)
    csv_matches = season_csv_matches(leagues_meta, teams, season)

    # خريطة الأيام: مفتاح (تاريخ, سلَغ البيت, سلَغ الضيف) عشان مفيش تكرار
    by_key: dict[tuple[str, str, str], dict] = {}
    for m in csv_matches:
        if not m["date"]:
            continue
        by_key[(m["date"], m["home_slug"], m["away_slug"])] = m
    # بيانات الموقع بتغلب: أسماء عربية أدق، ووقت بالساعة المصرية، ورابط صفحة المباراة
    for m in site_matches:
        if not m["date"]:
            continue
        by_key[(m["date"], m["home_slug"], m["away_slug"])] = m

    matches = [m for m in by_key.values() if m["date"]]
    days: dict[str, list[dict]] = {}
    for m in matches:
        days.setdefault(m["date"], []).append(m)
    # الدوري المصري: مصدره مش الموقع، فبينضاف هنا بالتشكيل والأحداث بتاعته.
    try:
        eg_days = [iso(today + dt.timedelta(days=n)) for n in range(-3, 4)]
        eg = egypt_bundle(eg_days)
        for day, rows in eg["days"].items():
            days.setdefault(day, []).extend(rows)
        eg_lineups, eg_events, eg_league = eg["lineups"], eg["events"], eg["league"]
    except Exception as exc:  # noqa: BLE001
        print(f"egypt: {exc}", file=sys.stderr)
        eg_lineups, eg_events, eg_league = {}, {}, None

    for date, items in days.items():
        items.sort(key=lambda x: (x.get("time") or "99:99", x.get("league", ""), x.get("home_ar", "")))

    dates = sorted(days.keys())
    coverage = {"from": dates[0] if dates else "", "to": dates[-1] if dates else ""}

    def on(day_iso: str) -> list[dict]:
        return days.get(day_iso, [])

    yesterday = iso(today - dt.timedelta(days=1))
    tomorrow = iso(today + dt.timedelta(days=1))

    played = sorted(
        (m for m in matches if m["hg"] is not None and m["date"] <= today_iso),
        key=lambda m: (m["date"], m.get("time") or ""),
        reverse=True,
    )

    resolved_counts = resolve_sources(matches)
    print(f"sources: {resolved_counts}", file=sys.stderr)

    leagues = []
    for lg in leagues_meta:
        slug = lg.get("slug", "")
        table = parse_standings(lg)
        league_days = [m for m in matches if m.get("league_slug") == slug]
        upcoming = sorted(
            (m for m in league_days if m["date"] >= today_iso),
            key=lambda m: (m["date"], m.get("time") or "99:99"),
        )[:20]
        results = sorted(
            (m for m in league_days if m["hg"] is not None and m["date"] <= today_iso),
            key=lambda m: (m["date"], m.get("time") or ""),
            reverse=True,
        )[:20]
        leagues.append({
            "slug": slug,
            "name": lg.get("name_ar", ""),
            "table": table,
            "upcoming": upcoming,
            "results": results,
        })

    live_rows = [
        {
            "slug": m["slug"],
            "league_code": "",
            "league": m["league"],
            "date": m["date"],
            "time": m["time"],
            "teams": f"{m['home_ar']} × {m['away_ar']}",
            "watch": "سيتم الإعلان عن القناة",
        }
        for m in site_matches
        if m["date"] == today_iso and (m.get("status") == "today") and m["hg"] is None
    ]

    try:
        news = parse_news(fetch("/news/"))
    except Exception as exc:  # noqa: BLE001
        print(f"news: {exc}", file=sys.stderr)
        news = []

    lineups_map = lineups()
    events_map = match_events()
    lineups_map.update(eg_lineups)
    events_map.update(eg_events)
    if eg_league:
        leagues.append(eg_league)

    data = {
        "generated_at": dt.datetime.now(dt.timezone.utc).replace(microsecond=0).isoformat().replace("+00:00", "Z"),
        "site": "https://khedmetak-eg.github.io/livekora/",
        "season": season,
        "source": "football-data.co.uk — البيانات معروضة على الموقع نفسه",
        "today_date": today_iso,
        "coverage": coverage,
        "today": on(today_iso),
        "yesterday": on(yesterday),
        "tomorrow": on(tomorrow),
        "recent": played[:40],
        "days": days,
        "leagues": leagues,
        "news": news,
        "lineups": lineups_map,
        "events": events_map,
        "counts": {
            "matches": len(matches),
            "days": len(days),
            "leagues": len(leagues),
            "teams": len(teams),
            "news": len(news),
            "lineups": len(lineups_map),
            "events": len(events_map),
        },
    }

    os.makedirs(os.path.join(ROOT, "data"), exist_ok=True)
    for path in (os.path.join(ROOT, "data", "data.json"), os.path.join(ROOT, "assets", "data.json")):
        with open(path, "w", encoding="utf-8") as fh:
            json.dump(data, fh, ensure_ascii=False, separators=(",", ":"))

    size = os.path.getsize(os.path.join(ROOT, "data", "data.json")) / 1024
    print(
        f"data.json: {len(on(today_iso))} today, {len(matches)} matches on {len(days)} days "
        f"({coverage['from']} → {coverage['to']}), {len(leagues)} leagues, {len(news)} news, {len(lineups_map)} lineups, "
        f"{size:.0f} KB"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
