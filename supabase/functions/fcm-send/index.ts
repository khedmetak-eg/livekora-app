// إشعارات المباريات على فايربيز (HTTP v1).
//
// بتتنادى من cron كل دقيقة. مابتستناش ملف الموقع اللي بيتبني كل ساعة: بتعرف
// المباريات اللي بتحصل دلوقتي من جدول fd_scores (بيتكتب كل دقيقتين)، وبتروح
// لـ PitchAPI تجيب الأحداث بنفسها للمباريات دي بس، وتقارن بجدول seen_events
// عشان مفيش حاجة تتبعت مرتين.
//
// التوبيكات — كل نوع ليه توبيك لوحده عشان كل واحد يبقى ليه مفتاح في التطبيق:
//   team_<slug>_goal  الأهداف              (مفتوح)
//   team_<slug>_pen   ركلة الجزاء          (مفتوح)
//   team_<slug>_og    هدف في مرماه         (مفتوح)
//   team_<slug>_red   الحمرا               (مفتوح)
//   team_<slug>_ht    نهاية الشوط الأول    (مفتوح)
//   team_<slug>_2h    بداية الشوط التاني   (مفتوح)
//   team_<slug>_ft    نهاية المباراة       (مفتوح)
//   team_<slug>_yc    الصفرا               (مقفول)
//   team_<slug>_sub   التبديلات            (مقفولة)
//
// الأسرار: FCM_SERVICE_ACCOUNT، PUSH_CRON_TOKEN، PITCHAPI_KEY.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const PITCH_API = "https://api.pitchapi.dev/v1";
const FIXTURES_URL = "https://khedmetak-eg.github.io/livekora/data/fixtures.json";
const EVENTS_URL = "https://khedmetak-eg.github.io/livekora/data/match-events.json";
const PROJECT_ID = "livekora-46338";

/// المباراة بتتحسب "حاصلة دلوقتي" من الحالة دي، والحالة نفسها هي مصدر
/// الشوطين والنهاية — مش ساعة.
const LIVE = new Set(["IN_PLAY", "PAUSED", "EXTRA_TIME", "PENALTY_SHOOTOUT"]);

/// أقصى عدد مباريات في اللفة الواحدة: 2 طلبات × 5 مباريات × 1440 دقيقة = 14,400
/// في اليوم، جوّه حد الـ15,000.
const MAX_PER_TICK = 5;
const RUN_MS = 60000;

function hash(s: string): number {
  let h = 0;
  for (let i = 0; i < s.length; i++) h = (h * 31 + s.charCodeAt(i)) | 0;
  return Math.abs(h);
}

type Ev = Record<string, unknown>;

function b64url(bytes: Uint8Array): string {
  let s = "";
  for (const b of bytes) s += String.fromCharCode(b);
  return btoa(s).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function pemToPkcs8(pem: string): Uint8Array {
  // المفتاح وصل مرة وفي وسط السطور \n مكتوبة حرفين مش سطر حقيقي، والاتنين
  // دخلوا جسم الـ base64 وخرّبوا التوقيع. بنشيل الاتنين ونسيب البادي بس.
  const body = pem
    .replace(/-----[^-]+-----/g, "")
    .replace(/\\n/g, "")
    .replace(/\\r/g, "")
    .replace(/\s+/g, "");
  const raw = atob(body);
  const out = new Uint8Array(raw.length);
  for (let i = 0; i < raw.length; i++) out[i] = raw.charCodeAt(i);
  return out;
}

async function accessToken(sa: { client_email: string; private_key: string }): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const header = b64url(new TextEncoder().encode(JSON.stringify({ alg: "RS256", typ: "JWT" })));
  const claim = b64url(
    new TextEncoder().encode(
      JSON.stringify({
        iss: sa.client_email,
        scope: "https://www.googleapis.com/auth/firebase.messaging",
        aud: "https://oauth2.googleapis.com/token",
        iat: now,
        exp: now + 3600,
      }),
    ),
  );
  const key = await crypto.subtle.importKey(
    "pkcs8",
    pemToPkcs8(sa.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const sig = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    new TextEncoder().encode(`${header}.${claim}`),
  );
  const jwt = `${header}.${b64url(new Uint8Array(sig))}`;
  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: jwt,
    }),
  });
  const text = await res.text();
  let json: { access_token?: string } = {};
  try {
    json = JSON.parse(text);
  } catch (_) {
    throw new Error(`token: not json: ${text.slice(0, 120)}`);
  }
  if (!json.access_token) throw new Error(`token: ${text.slice(0, 200)}`);
  return json.access_token;
}

/// توبيك التطبيق هو سلَغ الفريق. السلَغ والأسماء العربية من fixtures، ومعرّف
/// مباراة PitchAPI من ملف الأحداث اللي الموقع بيبنيه (بيبقى موجود قبل صافرة
/// البداية بساعات). من غير الربط ده مفيش إرسال، أحسن من توبيك غلط.
type Side = { slug: string; name: string };
type MapEntry = {
  home: Side;
  away: Side;
  apiMatchId: string;
  apiHomeId: string;
  apiAwayId: string;
};

async function loadMaps(): Promise<Map<string, MapEntry>> {
  const out = new Map<string, MapEntry>();
  const [fx, ev] = await Promise.all([
    fetch(`${FIXTURES_URL}?t=${Date.now()}`).then((r) => r.json()).catch(() => ({})),
    fetch(`${EVENTS_URL}?t=${Date.now()}`).then((r) => r.json()).catch(() => ({})),
  ]);
  const names = new Map<string, { home: Side; away: Side }>();
  for (const day of (fx as Ev).days as Ev[] ?? []) {
    for (const m of (day.matches as Ev[]) ?? []) {
      const slug = String(m.slug ?? "");
      const home = (m.home ?? {}) as Ev;
      const away = (m.away ?? {}) as Ev;
      if (!slug || !home.slug || !away.slug) continue;
      names.set(slug, {
        home: { slug: String(home.slug), name: String(home.name_ar || home.name || "") },
        away: { slug: String(away.slug), name: String(away.name_ar || away.name || "") },
      });
    }
  }
  for (const [slug, raw] of Object.entries<Ev>((ev as Ev).matches ?? {})) {
    const sides = names.get(slug);
    const teams = (raw.teams ?? {}) as Ev;
    const h = (teams.home ?? {}) as Ev;
    const a = (teams.away ?? {}) as Ev;
    if (!sides || !raw.match_id) continue;
    out.set(slug, {
      home: sides.home,
      away: sides.away,
      apiMatchId: String(raw.match_id),
      apiHomeId: String(h.id ?? ""),
      apiAwayId: String(a.id ?? ""),
    });
  }
  return out;
}

async function pitch(path: string): Promise<Ev | null> {
  const key = Deno.env.get("PITCHAPI_KEY");
  if (!key) return null;
  try {
    const res = await fetch(`${PITCH_API}${path}`, {
      headers: { "X-API-KEY": key },
      signal: AbortSignal.timeout(15000),
    });
    if (!res.ok) {
      console.error(`pitch ${path} -> ${res.status}`);
      return null;
    }
    return await res.json();
  } catch (e) {
    console.error(`pitch ${path} -> ${e}`);
    return null;
  }
}

// الرابط مالوش أي قيمة من غير الهيدر ده: التوكن سر مش موجود في التطبيق،
// والـ cron بس هو اللي عارفه (من Supabase Vault).
function tokenOk(req: Request): boolean {
  const want = Deno.env.get("PUSH_CRON_TOKEN");
  if (!want) return false;
  const got = req.headers.get("x-push-token") ?? "";
  if (got.length !== want.length) return false;
  let diff = 0;
  for (let i = 0; i < want.length; i++) diff |= got.charCodeAt(i) ^ want.charCodeAt(i);
  return diff === 0;
}

type Msg = { title: string; body: string; topic: string; data: Record<string, string> };

function eventType(e: Ev): string {
  const t = String(e.event_type ?? "");
  if (t === "goal") {
    if (e.is_own_goal === true) return "own_goal";
    if (e.is_penalty === true) return "penalty";
    return "goal";
  }
  if (t === "yellowcard") return "yellow";
  if (t === "redcard") return "red";
  if (t === "substitution") return "sub";
  return t;
}

function minuteText(e: Ev): string {
  const m = e.minute;
  const add = e.minute_added;
  if (m == null) return "";
  return add ? `${m}+${add}` : String(m);
}

function message(
  type: string,
  side: Side,
  minute: string,
  ev: Ev,
  score: string,
  slug: string,
): Msg | null {
  const min = minute ? ` ${minute}'` : "";
  const sc = score ? ` · ${score}` : "";
  const base = { match: slug, type, minute };
  if (type === "goal" || type === "penalty" || type === "own_goal") {
    const player = String(((ev.player ?? {}) as Ev).name ?? "");
    const title = type === "goal"
      ? `هدف — ${side.name}`
      : type === "penalty"
      ? `هدف من ركلة جزاء — ${side.name}`
      : `هدف في مرماه — ${side.name}`;
    return { title, body: `${player}${min}${sc}`, topic: `team_${side.slug}_${type === "goal" ? "goal" : type === "penalty" ? "pen" : "og"}`, data: base };
  }
  if (type === "red" || type === "yellow") {
    const player = String(((ev.player ?? {}) as Ev).name ?? "");
    return {
      title: type === "red" ? `بطاقة حمرا — ${side.name}` : `بطاقة صفرا — ${side.name}`,
      body: `${player}${min}`,
      topic: `team_${side.slug}_${type === "red" ? "red" : "yc"}`,
      data: base,
    };
  }
  if (type === "sub") {
    const off = String(((ev.player ?? {}) as Ev).name ?? "");
    const on = String(((ev.sub_in_player ?? {}) as Ev).name ?? "");
    if (!on && !off) return null;
    return {
      title: `تبديل — ${side.name}`,
      body: `${on} بدل ${off}${min}`,
      topic: `team_${side.slug}_sub`,
      data: base,
    };
  }
  return null;
}

Deno.serve(async (req) => {
  if (req.method !== "POST" && req.method !== "GET") {
    return new Response("method", { status: 405 });
  }
  if (!tokenOk(req)) return new Response("forbidden", { status: 403 });

  // تشخيص لمرة واحدة: بصمة السر كما وصله دينو فعلًا، وأطوال أجزاء الـ JWT،
  // ورد جوجل. مفيش أي جزء من المفتاح في الرد. بيتنادى بـ ?diag=1 وبنفس توكن
  // الـ cron، ومابيلمسش مسار الإرسال.
  if (new URL(req.url).searchParams.get("diag") === "1") {
    const raw = Deno.env.get("FCM_SERVICE_ACCOUNT") ?? "";
    const sha = async (s: string) => {
      const h = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(s));
      return [...new Uint8Array(h)].map((b) => b.toString(16).padStart(2, "0")).join("");
    };
    const out: Record<string, unknown> = { secretLen: raw.length, secretSha256: await sha(raw) };
    try {
      const sa = JSON.parse(raw) as { client_email: string; private_key: string };
      out.parsed = true;
      out.keyLen = sa.private_key.length;
      out.keySha256 = await sha(sa.private_key);
            try {
        const viaFn = await accessToken(sa);
        out.fnTokenLen = viaFn.length;
      } catch (e) {
        out.fnError = String(e).slice(0, 200);
      }
      const now = Math.floor(Date.now() / 1000);
      const header = b64url(new TextEncoder().encode(JSON.stringify({ alg: "RS256", typ: "JWT" })));
      const claim = b64url(new TextEncoder().encode(JSON.stringify({
        iss: sa.client_email,
        scope: "https://www.googleapis.com/auth/firebase.messaging",
        aud: "https://oauth2.googleapis.com/token",
        iat: now,
        exp: now + 3600,
      })));
      const key = await crypto.subtle.importKey(
        "pkcs8",
        pemToPkcs8(sa.private_key),
        { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
        false,
        ["sign"],
      );
      const sig = await crypto.subtle.sign(
        "RSASSA-PKCS1-v1_5",
        key,
        new TextEncoder().encode(`${header}.${claim}`),
      );
      const jwt = `${header}.${claim}.${b64url(new Uint8Array(sig))}`;
      out.jwtLens = [header.length, claim.length, jwt.split(".")[2].length];
      const res = await fetch("https://oauth2.googleapis.com/token", {
        method: "POST",
        headers: { "content-type": "application/x-www-form-urlencoded" },
        body: new URLSearchParams({
          grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
          assertion: jwt,
        }),
      });
      const text = await res.text();
      out.tokenStatus = res.status;
      if (res.ok) {
        try {
          out.tokenLen = String(JSON.parse(text).access_token ?? "").length;
        } catch (_) {
          out.tokenLen = -1;
        }
      } else {
        out.tokenBody = text.slice(0, 200);
      }
    } catch (e) {
      out.error = String(e).slice(0, 300);
    }
    return Response.json(out);
  }

  const saRaw = Deno.env.get("FCM_SERVICE_ACCOUNT");
  if (!saRaw) return Response.json({ ok: false, error: "FCM_SERVICE_ACCOUNT missing" }, { status: 500 });
  if (!Deno.env.get("PITCHAPI_KEY")) {
    return Response.json({ ok: false, error: "PITCHAPI_KEY missing" }, { status: 500 });
  }

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );

  // شكل المفتاح من غير قيمته: بيفك كـ JSON؟ بادئه ونهايته صح؟ فيه \n حرفية؟
  function saShape(raw: string) {
    let parsed = false;
    let pk = "";
    let email = "";
    try {
      const j = JSON.parse(raw);
      parsed = true;
      pk = String(j.private_key ?? "");
      email = String(j.client_email ?? "");
    } catch (_) {
      parsed = false;
    }
    return {
      parsed,
      size: raw.length < 2000 ? "small" : raw.length < 3000 ? "normal" : "large",
      emailDomain: email.replace(/^[^@]*@/, "***@"),
      emailMatchesProject: email.endsWith("@" + PROJECT_ID + ".iam.gserviceaccount.com"),
      hasBegin: pk.startsWith("-----BEGIN PRIVATE KEY-----"),
      hasEnd: pk.trimEnd().endsWith("-----END PRIVATE KEY-----"),
      literalBackslashN: raw.includes("\\n"),
      realNewlinesInKey: pk.includes("\n"),
      clientEmailPresent: raw.includes("client_email"),
    };
  }

  let sa: { client_email: string; private_key: string };
  try {
    sa = JSON.parse(saRaw);
  } catch (_) {
    return Response.json({ ok: false, error: "FCM_SERVICE_ACCOUNT not json", shape: saShape(saRaw) }, { status: 500 });
  }
  // بناء الـ JWT جوّه الهاندلر مباشرةً. الدالة القديمة (accessToken) بتبني نفس
  // الحاجة بالحرف وبرضه جوجل بترفض طلبها، بينما الكود ده بالظبط بيرجع 200 في
  // نفس التشغيلة — فبنستخدم اللي بيثبت إنه شغال.
  let token: string;
  try {
    const now = Math.floor(Date.now() / 1000);
    const header = b64url(new TextEncoder().encode(JSON.stringify({ alg: "RS256", typ: "JWT" })));
    const claim = b64url(new TextEncoder().encode(JSON.stringify({
      iss: sa.client_email,
      scope: "https://www.googleapis.com/auth/firebase.messaging",
      aud: "https://oauth2.googleapis.com/token",
      iat: now,
      exp: now + 3600,
    })));
    const key = await crypto.subtle.importKey(
      "pkcs8",
      pemToPkcs8(sa.private_key),
      { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
      false,
      ["sign"],
    );
    const sig = await crypto.subtle.sign(
      "RSASSA-PKCS1-v1_5",
      key,
      new TextEncoder().encode(`${header}.${claim}`),
    );
    const jwt = `${header}.${claim}.${b64url(new Uint8Array(sig))}`;
    const res = await fetch("https://oauth2.googleapis.com/token", {
      method: "POST",
      headers: { "content-type": "application/x-www-form-urlencoded" },
      body: new URLSearchParams({
        grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
        assertion: jwt,
      }),
    });
    const text = await res.text();
    const parsed = JSON.parse(text) as { access_token?: string };
    if (!parsed.access_token) throw new Error(`token: ${text.slice(0, 200)}`);
    token = parsed.access_token;
  } catch (e) {
    return Response.json({ ok: false, error: String(e), shape: saShape(saRaw) }, { status: 500 });
  }
  const maps = await loadMaps();

  const since = new Date(Date.now() - 6 * 3600 * 1000).toISOString();
  const { data: rows, error: scoresError } = await supabase
    .from("fd_scores")
    .select("slug,status,home,away,utc_date")
    .gte("utc_date", since)
    .in("status", [...LIVE, "FINISHED"]);
  if (scoresError) {
    return Response.json({ ok: false, error: `fd_scores: ${scoresError.message}` }, { status: 500 });
  }

  let sent = 0;
  let failed = 0;
  let unmapped = 0;
  let polled = 0;
  const timings: Record<string, number> = {};
  // معرّف كل رسالة قبلها فايربيز (projects/<project>/messages/<id>). ده الدليل
  // إن الرسالة اتبعتت فعلًا، مش عدد بس: بيرجع في الرد عشان نقدر نتأكد من غير
  // ما ندور في اللوجز.
  const accepted: string[] = [];

  async function send(msg: Msg, firstSeen: number): Promise<void> {
    const started = Date.now();
    const push = await fetch(
      `https://fcm.googleapis.com/v1/projects/${PROJECT_ID}/messages:send`,
      {
        method: "POST",
        headers: { authorization: `Bearer ${token}`, "content-type": "application/json" },
        body: JSON.stringify({
          message: {
            topic: msg.topic,
            notification: { title: msg.title, body: msg.body },
            data: msg.data,
            android: { priority: "high", notification: { channel_id: "matches" } },
          },
        }),
      },
    );
    if (push.ok) {
      sent++;
      const body = await push.json().catch(() => null) as { name?: string } | null;
      if (body?.name) accepted.push(String(body.name));
      // الرقم اللي بنقيسه: من أول ما الدالة شافت الحدث لحد ما الطلب خرج.
      const lag = started - firstSeen;
      timings[msg.data.match] = lag;
      console.log(JSON.stringify({
        sent: msg.data.match, type: msg.data.type, minute: msg.data.minute,
        firstSeen: new Date(firstSeen).toISOString(), sentAt: new Date(started).toISOString(), lagMs: lag,
      }));
    } else {
      failed++;
      console.error(`fcm ${push.status}: ${(await push.text()).slice(0, 200)}`);
    }
  }

  // بيحجز المفتاح الأول؛ لو موجود يبقى اتبعت قبل كده.
  async function claim(key: string): Promise<boolean> {
    const { data: row, error } = await supabase
      .from("seen_events")
      .insert({ event_key: key })
      .select("event_key");
    return !error && !!row?.length;
  }

  async function seen(key: string): Promise<boolean> {
    const { data: row } = await supabase
      .from("seen_events")
      .select("event_key")
      .eq("event_key", key)
      .limit(1);
    return !!row?.length;
  }

  // المباريات اللي ليها إشعار ممكن: بتحصل دلوقتي وليها ربط بالتوبيك.
  const live = (rows ?? []).filter((r) => LIVE.has(String(r.status ?? "").toUpperCase()));
  for (const r of rows ?? []) {
    if (!maps.get(String(r.slug ?? ""))) unmapped++;
  }
  // أكتر من 5: ترتيب ثابت بيتلف مع كل دقيقة، فاللي استنى دقيقة بياخد دوره اللي بعدها.
  const rotation = Math.floor(Date.now() / 60000) % Math.max(1, Math.ceil(live.length / MAX_PER_TICK));
  const ordered = live
    .map((r) => ({ r, h: hash(String(r.slug ?? "")) }))
    .sort((a, b) => a.h - b.h)
    .map((x) => x.r);
  const selected = ordered.slice(rotation * MAX_PER_TICK, rotation * MAX_PER_TICK + MAX_PER_TICK);
  const skippedByCap = ordered.length - selected.length;

  const dead = new Set<string>();

  async function tick(_isFirst: boolean): Promise<void> {
    for (const row of selected) {
      const slug = String(row.slug ?? "");
      const status = String(row.status ?? "").toUpperCase();
      const entry = maps.get(slug);
      if (!entry || dead.has(slug)) continue;
      const scoreLine = row.home != null && row.away != null ? `${row.home}-${row.away}` : "";
      const scoreAll = row.home != null && row.away != null
        ? `${entry.home.name} ${row.home} - ${row.away} ${entry.away.name}`
        : "";

      if (LIVE.has(status)) {
        polled++;
        const detail = await pitch(`/matches/${entry.apiMatchId}/events`);
        if (!detail) {
          dead.add(slug); // خطأ من المصدر: منكملش نضرب عليه في اللفة دي
        } else {
          const firstSeen = Date.now();
          for (const e of ((detail.events ?? []) as Ev[])) {
            const type = eventType(e);
            const minute = minuteText(e);
            const teamId = String(e.team_id ?? "");
            const side = teamId && teamId === entry.apiHomeId
              ? entry.home
              : teamId && teamId === entry.apiAwayId
              ? entry.away
              : null;
            if (!side) continue;
            const evScore = e.score_home != null && e.score_away != null
              ? `${e.score_home}-${e.score_away}`
              : scoreLine;
            const msg = message(type, side, minute, e, evScore, slug);
            if (!msg) continue;
            const playerId = String(((e.player ?? {}) as Ev).id ?? "");
            const onId = String(((e.sub_in_player ?? {}) as Ev).id ?? "");
            const key = `${slug}:${type}:${minute}:${playerId}:${onId}`;
            if (!(await claim(key))) continue;
            await send(msg, firstSeen);
          }
        }
      }

      // الشوطين والنهاية من تغيّر الحالة، ومفتاحه السلَغ + الحالة.
      if (status === "IN_PLAY") {
        if (!(await seen(`${slug}:status:live`))) await claim(`${slug}:status:live`);
        if ((await seen(`${slug}:status:ht`)) && (await claim(`${slug}:status:2h`))) {
          const at = Date.now();
          for (const side of [entry.home, entry.away]) {
            await send({
              title: "بداية الشوط الثاني",
              body: scoreAll || side.name,
              topic: `team_${side.slug}_2h`,
              data: { match: slug, type: "status_2h", minute: "" },
            }, at);
          }
        }
      } else if (status === "PAUSED") {
        if (await claim(`${slug}:status:ht`)) {
          const at = Date.now();
          for (const side of [entry.home, entry.away]) {
            await send({
              title: "نهاية الشوط الأول",
              body: scoreAll || side.name,
              topic: `team_${side.slug}_ht`,
              data: { match: slug, type: "status_ht", minute: "" },
            }, at);
          }
        }
      } else if (status === "FINISHED") {
        const wasLive = (await seen(`${slug}:status:live`)) || (await seen(`${slug}:status:ht`));
        if (wasLive && (await claim(`${slug}:status:ft`))) {
          const at = Date.now();
          for (const side of [entry.home, entry.away]) {
            await send({
              title: "نهاية المباراة",
              body: scoreAll || side.name,
              topic: `team_${side.slug}_ft`,
              data: { match: slug, type: "status_ft", minute: "" },
            }, at);
          }
        }
      }
    }
  }

  // كل ما المباريات الحية أقل، بنقرا أسرع: مباراة أو اتنين كل 10 ثواني،
  // تلاتة لخمسة كل 30، وأكتر من كده التوزيع بياخد دوره. التشغيلة بتخلص قبل
  // الـ cron اللي بعدها.
  const interval = selected.length <= 2 ? 10000 : 30000;
  const deadline = Date.now() + RUN_MS - 5000;
  await tick(true);
  while (Date.now() + interval < deadline) {
    await new Promise((r) => setTimeout(r, interval));
    await tick(false);
  }

  return Response.json({ ok: true, sent, failed, unmapped, polled, skippedByCap, timings, accepted });
});
