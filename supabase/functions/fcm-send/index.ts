// دالة إرسال إشعارات المباريات على فايربيز (HTTP v1).
//
// بتتنادى من cron كل دقيقة. بتقرا أحداث الموقع، بتقارنها بجدول seen_events
// عشان مفيش حدث يتبعت مرتين، وبتبعت لتوبيك الفريق: team_<slug> للأهداف
// والحمرا، وteam_<slug>_yc للصفرا.
//
// السر المطلوب: FCM_SERVICE_ACCOUNT (JSON حساب الخدمة من فايربيز).
// اختياري: LK_EVENTS_URL لو مسار الأحداث اتغير.
// السر التاني: PUSH_CRON_TOKEN — أي طلب من غير هيدر x-push-token مطابق بيرجع 403.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const EVENTS_URL =
  Deno.env.get("LK_EVENTS_URL") ??
  "https://khedmetak-eg.github.io/livekora/data/match-events.json";
const FIXTURES_URL = "https://khedmetak-eg.github.io/livekora/data/fixtures.json";
const PROJECT_ID = "livekora-46338";

type Ev = Record<string, unknown>;

function b64url(bytes: Uint8Array): string {
  let s = "";
  for (const b of bytes) s += String.fromCharCode(b);
  return btoa(s).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function pemToPkcs8(pem: string): Uint8Array {
  const body = pem.replace(/-----[^-]+-----/g, "").replace(/\s+/g, "");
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
  const jwt = `${header}.${claim}.${b64url(new Uint8Array(sig))}`;
  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: jwt,
    }),
  });
  const json = await res.json();
  if (!json.access_token) throw new Error(`token: ${JSON.stringify(json)}`);
  return json.access_token as string;
}

/// مفتاح التوبيك هو سلَغ الفريق زي ما التطبيق شايفه. الأحداث بتيجي بمعرّف
/// الفريق (t_xxx)، فبنبني الخريطة من مباريات الموقع نفسها.
async function teamSlugs(): Promise<Map<string, string>> {
  const map = new Map<string, string>();
  try {
    const res = await fetch(`${FIXTURES_URL}?t=${Date.now()}`);
    const data = await res.json();
    for (const day of data.days ?? []) {
      for (const m of day.matches ?? []) {
        const home = m.home ?? {};
        const away = m.away ?? {};
        if (home.id && home.slug) map.set(String(home.id), String(home.slug));
        if (away.id && away.slug) map.set(String(away.id), String(away.slug));
      }
    }
  } catch (_) {
    // من غير الخريطة بنبعتش؛ أحسن من إشعار على توبيك غلط.
  }
  return map;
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

Deno.serve(async (req) => {
  if (req.method !== "POST" && req.method !== "GET") {
    return new Response("method", { status: 405 });
  }
  if (!tokenOk(req)) return new Response("forbidden", { status: 403 });
  const saRaw = Deno.env.get("FCM_SERVICE_ACCOUNT");
  if (!saRaw) return Response.json({ ok: false, error: "FCM_SERVICE_ACCOUNT missing" }, { status: 500 });

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );

  const sa = JSON.parse(saRaw);
  const token = await accessToken(sa);
  const slugs = await teamSlugs();

  const res = await fetch(`${EVENTS_URL}?t=${Date.now()}`);
  const data = await res.json();

  let sent = 0;
  for (const [matchId, match] of Object.entries<Ev>(data.matches ?? {})) {
    for (const [i, e] of ((match.events as Ev[]) ?? []).entries()) {
      const type = String(e.type ?? "");
      const minute = String(e.display_minute ?? e.minute ?? "");
      const teamId = String(e.team_id ?? "");
      const slug = slugs.get(teamId);
      if (!slug) continue;
      if (!["goal", "penalty", "own_goal", "red", "yellow"].includes(type)) continue;

      const key = `${matchId}:${i}:${type}:${minute}`;
      const { data: row, error } = await supabase
        .from("seen_events")
        .insert({ event_key: key })
        .select("event_key");
      if (error || !row?.length) continue; // اتبعت قبل كده

      const title = type === "yellow" ? "بطاقة صفرا" : type === "red" ? "بطاقة حمرا" : "هدف";
      const player = (e.player as Ev)?.name ?? "";
      const body = player ? `${title}: ${player} — ${minute}'` : `${title} — ${minute}'`;
      const topic = type === "yellow" ? `team_${slug}_yc` : `team_${slug}`;

      const push = await fetch(
        `https://fcm.googleapis.com/v1/projects/${PROJECT_ID}/messages:send`,
        {
          method: "POST",
          headers: { authorization: `Bearer ${token}`, "content-type": "application/json" },
          body: JSON.stringify({
            message: {
              topic,
              notification: { title, body },
              data: { match: matchId, type, minute },
              android: { priority: "high", notification: { channel_id: "matches" } },
            },
          }),
        },
      );
      if (push.ok) sent++;
    }
  }
  return Response.json({ ok: true, sent });
});
