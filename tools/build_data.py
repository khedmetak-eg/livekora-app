#!/usr/bin/env python3
"""يبني data.json لتطبيق لايف كورة من صفحات الموقع نفسه.

المصدر الوحيد هو الموقع المنشور (نفس الصفحات اللي الزائر بيشوفها)، عشان
التطبيق والموقع ما يتناقضوش أبداً. لو ظهرت ملفات JSON تحت /data/ على
الموقع، السكربت بيقرأها الأول، وإلا بيقرأ صفحات HTML.

    python3 tools/build_data.py            # يكتب data/data.json و assets/data.json
"""
from __future__ import annotations

import datetime as dt
import json
import os
import re
import sys
import urllib.error
import urllib.request

BASE = os.environ.get("LK_BASE", "https://khedmetak-eg.github.io/livekora").rstrip("/")
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TIMEOUT = 30

CARD = re.compile(
    r'<a class="match" href="/livekora/match/([^"/]+)/" data-home="([^"]*)" data-away="([^"]*)" data-date="([^"]*)">(.*?)</a>',
    re.S,
)
LEAGUE_NAME = re.compile(r'class="match-league">([^<]+)<')
CHIP = re.compile(r'class="chip chip-([a-z]+)"')
KICKOFF = re.compile(r'class="kickoff">([^<]+)<')
SCORE = re.compile(r'class="score"><b>(\d+)</b><i>-</i><b>(\d+)</b>')
TN = re.compile(r'class="tn">([^<]+)<')
MATCH_DATE_LABEL = re.compile(r'class="match-date">([^<]+)<')
STANDING_ROW = re.compile(r'<tr class="([^"]*)" data-team="([^"]*)">(.*?)</tr>', re.S)
NEWS_ART = re.compile(r'<article class="card card-pad news-item" id="([^"]+)">(.*?)</article>', re.S)
LIVE_ROW = re.compile(
    r'<div class="live-row" data-match="([^"]+)" data-league="([^"]*)" data-league-name="([^"]*)" data-date="([^"]*)" data-time="([^"]*)">(.*?)</div>\s*</div>',
    re.S,
)
LEAGUE_CARD = re.compile(r'<a class="card league-card" href="/livekora/league/([^"/]+)/">(.*?)</a>', re.S)


def fetch(path: str) -> str:
    url = BASE + path
    req = urllib.request.Request(url, headers={"User-Agent": "livekora-app-data/1.0"})
    with urllib.request.urlopen(req, timeout=TIMEOUT) as r:
        return r.read().decode("utf-8", "replace")


def try_json(path: str):
    """لو الموقع بقى بينشر JSON تحت /data/ نستخدمه."""
    try:
        return json.loads(fetch(path))
    except Exception:
        return None


def clean(s: str) -> str:
    s = re.sub(r"<[^>]+>", "", s)
    s = s.replace("&nbsp;", " ").replace("&amp;", "&").replace("&quot;", '"').replace("&#39;", "'")
    return re.sub(r"\s+", " ", s).strip()


def parse_cards(html: str, league_slug: str = "", league_name: str = "") -> list[dict]:
    out = []
    for m in CARD.finditer(html):
        slug, home, away, date, body = m.groups()
        lm = LEAGUE_NAME.search(body)
        chip = CHIP.search(body)
        kick = KICKOFF.search(body)
        score = SCORE.search(body)
        names = TN.findall(body)
        item = {
            "slug": slug,
            "date": date,
            "home": home,
            "away": away,
            "home_ar": clean(names[0]) if len(names) > 0 else home,
            "away_ar": clean(names[1]) if len(names) > 1 else away,
            "league_slug": league_slug,
            "league": clean(lm.group(1)) if lm else league_name,
            "status": chip.group(1) if chip else ("done" if score else "upcoming"),
            "time": clean(kick.group(1)) if kick else "",
            "hg": int(score.group(1)) if score else None,
            "ag": int(score.group(2)) if score else None,
        }
        if item["hg"] is not None and item["status"] == "upcoming":
            item["status"] = "done"
        out.append(item)
    return out


def parse_standings(html: str) -> list[dict]:
    rows = []
    start = html.find('<table class="standings">')
    if start < 0:
        return rows
    table = html[start : html.find("</table>", start)]
    for m in STANDING_ROW.finditer(table):
        zone, team, body = m.groups()
        def f(key: str):
            mm = re.search(r'data-f="%s">([^<]*)<' % key, body)
            return mm.group(1).strip() if mm else ""
        slug = re.search(r'href="/livekora/team/([^"/]+)/"', body)
        name = re.search(r'<td class="team-cell">.*?<span>([^<]+)</span>', body, re.S)
        pos = re.search(r'<td class="rank">(\d+)<', body)
        form = re.findall(r'class="f f-([wdl])"', body)
        try:
            pts = int(f("pts"))
        except ValueError:
            pts = 0
        rows.append({
            "pos": int(pos.group(1)) if pos else len(rows) + 1,
            "name_en": clean(team),
            "team": clean(name.group(1)) if name else clean(team),
            "team_slug": slug.group(1) if slug else "",
            "zone": (zone or "").replace("zone-", ""),
            "played": int(f("p") or 0),
            "w": int(f("w") or 0),
            "d": int(f("d") or 0),
            "l": int(f("l") or 0),
            "gf": int(f("gf") or 0),
            "ga": int(f("ga") or 0),
            "gd": f("gd"),
            "pts": pts,
            "form": "".join(x.upper() for x in form),
        })
    return rows


def slugify(name: str) -> str:
    s = name.lower().strip()
    s = s.replace("'", "").replace("\u2019", "").replace(".", "")
    s = re.sub(r"[^a-z0-9]+", "-", s)
    return s.strip("-")


def crest_url(slug: str) -> str:
    return f"{BASE}/assets/crests/{slug}.png" if slug else ""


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
            raw = body_m.group(1)
            for chunk in re.split(r"</p>", raw):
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


def parse_sections(html: str) -> dict[str, list[dict]]:
    """يقسم صفحة /matches/ إلى أمس/اليوم/غداً."""
    out: dict[str, list[dict]] = {}
    for part in re.split(r'<section class="section">', html)[1:]:
        h2 = re.search(r"<h2>([^<]+)</h2>", part)
        if not h2:
            continue
        out[clean(h2.group(1))] = parse_cards(part)
    return out


def parse_match_page(html: str) -> dict:
    info: dict = {}
    desc = re.search(r'<p class="lede">(.*?)</p>', html, re.S) or re.search(
        r'<p style="[^"]*max-width[^"]*">(.*?)</p>', html, re.S
    )
    if desc:
        info["summary"] = clean(desc.group(1))
    stats = re.search(r"أرقام المباراة</h3>\s*<p[^>]*>(.*?)</p>", html, re.S)
    if stats:
        info["stats"] = clean(stats.group(1))
    return info


def main() -> int:
    leagues_json = try_json("/data/leagues.json")
    leagues: list[dict] = []
    index_html = fetch("/leagues/")
    slugs = [(m.group(1), clean(re.search(r"<h3>([^<]+)</h3>", m.group(2)).group(1)) if re.search(r"<h3>([^<]+)</h3>", m.group(2)) else m.group(1))
             for m in LEAGUE_CARD.finditer(index_html)]

    for slug, name in slugs:
        page = fetch(f"/league/{slug}/")
        standings = parse_standings(page)
        cards = parse_cards(page, slug, name)
        upcoming = [c for c in cards if c["hg"] is None]
        results = [c for c in cards if c["hg"] is not None]
        leagues.append({
            "slug": slug,
            "name": name,
            "table": standings,
            "upcoming": upcoming[:20],
            "results": results[:20],
        })

    matches_html = fetch("/matches/")
    sections = parse_sections(matches_html)
    name_to_slug = {l["name"]: l["slug"] for l in leagues}

    def attach(cards: list[dict]) -> list[dict]:
        for c in cards:
            if not c["league_slug"]:
                c["league_slug"] = name_to_slug.get(c["league"], "")
        return cards

    today = attach(sections.get("اليوم", []))
    yesterday = attach(sections.get("أمس", []))
    tomorrow = attach(sections.get("غداً", []))

    # كل المباريات اللي شفناها، بدون تكرار
    seen: dict[str, dict] = {}
    for group in [yesterday, today, tomorrow]:
        for c in group:
            seen.setdefault(c["slug"], c)
    for l in leagues:
        for c in l["upcoming"] + l["results"]:
            if c["slug"] in seen:
                for k, v in c.items():
                    if not seen[c["slug"]].get(k):
                        seen[c["slug"]][k] = v
            else:
                seen[c["slug"]] = c

    # ملخصات صفحات المباريات النهاردة وبكرة بس (عدد صغير، مش كل الموسم)
    for c in today + tomorrow:
        try:
            info = parse_match_page(fetch(f"/match/{c['slug']}/"))
            c.update(info)
        except Exception as exc:  # noqa: BLE001
            print(f"match page {c['slug']}: {exc}", file=sys.stderr)

    news_html = fetch("/news/")
    news = parse_news(news_html)

    live_html = fetch("/live/")
    live_rows = []
    for m in LIVE_ROW.finditer(live_html):
        slug, code, lname, date, time, body = m.groups()
        teams = re.search(r'class="lr-teams"><a[^>]*>([^<]+)</a>', body)
        watch = re.search(r'class="watch[^"]*">([^<]+)<', body)
        live_rows.append({
            "slug": slug,
            "league_code": code,
            "league": clean(lname),
            "date": date,
            "time": time,
            "teams": clean(teams.group(1)) if teams else "",
            "watch": clean(watch.group(1)) if watch else "",
        })

    # خريطة الاسم الإنجليزي → سلَغ الفريق، من جداول الدوريات (156 فريقاً)
    name_to_slug: dict[str, str] = {}
    for l in leagues:
        for row in l["table"]:
            name_en = row.get("name_en") or ""
            if name_en and row.get("team_slug"):
                name_to_slug[name_en] = row["team_slug"]
            row["crest"] = crest_url(row.get("team_slug", ""))

    for m in list(seen.values()) + today + yesterday + tomorrow:
        home_slug = name_to_slug.get(m.get("home", "")) or slugify(m.get("home", ""))
        away_slug = name_to_slug.get(m.get("away", "")) or slugify(m.get("away", ""))
        m["home_crest"] = crest_url(home_slug)
        m["away_crest"] = crest_url(away_slug)

    recent = [c for c in sorted(seen.values(), key=lambda x: (x["date"], x["time"]), reverse=True) if c["hg"] is not None][:40]

    data = {
        "generated_at": dt.datetime.now(dt.timezone.utc).replace(microsecond=0).isoformat().replace("+00:00", "Z"),
        "site": "https://khedmetak-eg.github.io/livekora/",
        "season": "2026/27",
        "source": "football-data.co.uk — البيانات معروضة على الموقع نفسه",
        "today_date": (today[0]["date"] if today else ""),
        "today": today,
        "yesterday": yesterday,
        "tomorrow": tomorrow,
        "recent": recent,
        "live": live_rows,
        "leagues": leagues,
        "news": news,
        "counts": {
            "matches": len(seen),
            "leagues": len(leagues),
            "teams": sum(len(l["table"]) for l in leagues),
            "news": len(news),
        },
    }

    os.makedirs(os.path.join(ROOT, "data"), exist_ok=True)
    for path in (os.path.join(ROOT, "data", "data.json"), os.path.join(ROOT, "assets", "data.json")):
        with open(path, "w", encoding="utf-8") as fh:
            json.dump(data, fh, ensure_ascii=False, separators=(",", ":"))
    print(
        f"data.json: {len(today)} today, {len(seen)} matches, {len(leagues)} leagues, "
        f"{len(news)} news, {len(live_rows)} live rows"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
