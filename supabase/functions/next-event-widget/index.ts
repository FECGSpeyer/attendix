// supabase/functions/next-event-widget/index.ts
// Deploy: automatically with the other functions (deploy/vps/functions).
//
// Data and answers of the iOS widget "Nächster Termin" (home screen, CarPlay).
// The widget runs without the app and has no login session. The app fetches a
// token for it; the token only reads the account's own next Termine and
// signs in or out of them (table widget_tokens).
//
// POST { action: "register", replaces? }   with the user's JWT -> { token }
// The others come with the anon key and the widget's token:
// POST { action: "events", token }         -> { events }
// POST { action: "answer", token, attendanceId, answer: "present" | "late" | "excused", reason? }
//                                          -> { ok, error? }; reason: one of the group's own list
// POST { action: "revoke", token }         logout -> { ok }
// An unknown or unused token answers 401 { error: "invalid_token" }.

import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";
import { applySelfStatus, berlinNow, loadAttendanceRules, SelfStatus } from "../_shared/self-status.ts";
import {
  activePersons,
  answeredInApp,
  DAYS_AHEAD,
  DAYS_BACK,
  hashToken,
  isToken,
  MAX_TOKENS_PER_USER,
  newToken,
  nextEvents,
  ownRows,
  pickedReason,
  PlayerRow,
  tokenExpired,
  TOUCH_MS,
} from "./widget.ts";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const ANON_KEY = Deno.env.get("SUPABASE_ANON_KEY")!;
const admin = createClient(SUPABASE_URL, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS_HEADERS });
  if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405);
  try {
    const body = await req.json().catch(() => null);
    if (body?.action === "register") return await register(req, body.replaces);

    if (!isToken(body?.token)) return json({ error: "invalid_token" }, 401);
    const tokenHash = await hashToken(body.token);
    if (body.action === "revoke") {
      const { error } = await admin.from("widget_tokens").delete().eq("token_hash", tokenHash);
      if (error) throw error;
      return json({ ok: true });
    }
    const userId = await tokenOwner(tokenHash);
    if (!userId) return json({ error: "invalid_token" }, 401);
    if (body.action === "events") return json({ events: await events(userId) });
    if (body.action === "answer") return await answer(userId, body);
    return json({ error: "unknown_action" }, 400);
  } catch (e) {
    console.error("[next-event-widget] failed:", e);
    return json({ error: "server_error" }, 500);
  }
});

async function register(req: Request, replaces: unknown): Promise<Response> {
  const userClient = createClient(SUPABASE_URL, ANON_KEY, {
    global: { headers: { Authorization: req.headers.get("Authorization") ?? "" } },
  });
  const { data, error: authError } = await userClient.auth.getUser();
  const userId = data?.user?.id;
  if (authError || !userId) return json({ error: "not_signed_in" }, 401);

  const token = newToken();
  const { error } = await admin.from("widget_tokens").insert({ token_hash: await hashToken(token), user_id: userId });
  if (error) throw error;
  if (isToken(replaces)) {
    await admin.from("widget_tokens").delete().eq("token_hash", await hashToken(replaces)).eq("user_id", userId);
  }
  const { data: old } = await admin.from("widget_tokens").select("token_hash").eq("user_id", userId)
    .order("last_used_at", { ascending: false }).range(MAX_TOKENS_PER_USER, MAX_TOKENS_PER_USER + 99);
  if (old?.length) {
    await admin.from("widget_tokens").delete().in("token_hash", old.map((r: { token_hash: string }) => r.token_hash));
  }
  return json({ token });
}

async function tokenOwner(tokenHash: string): Promise<string | null> {
  const { data: row, error } = await admin.from("widget_tokens")
    .select("user_id, last_used_at").eq("token_hash", tokenHash).maybeSingle();
  if (error) throw error;
  if (!row || tokenExpired(row.last_used_at)) return null;
  if (Date.now() - Date.parse(row.last_used_at) > TOUCH_MS) {
    await admin.from("widget_tokens").update({ last_used_at: new Date().toISOString() }).eq("token_hash", tokenHash);
  }
  return row.user_id;
}

/** The account's active person in each of its groups. */
async function personsOf(userId: string): Promise<PlayerRow[]> {
  const { data: memberships, error } = await admin.from("tenantUsers").select("tenantId").eq("userId", userId);
  if (error) throw error;
  const tenantIds = [...new Set((memberships ?? []).map((m: { tenantId: number }) => Number(m.tenantId)))];
  if (!tenantIds.length) return [];
  const { data: players, error: playerError } = await admin.from("player")
    .select("id, tenantId, left, pending").eq("appId", userId).in("tenantId", tenantIds);
  if (playerError) throw playerError;
  return activePersons((players ?? []) as PlayerRow[], tenantIds);
}

function dayFromToday(days: number): string {
  const d = new Date(`${berlinNow().slice(0, 10)}T00:00:00Z`);
  d.setUTCDate(d.getUTCDate() + days);
  return d.toISOString();
}

async function events(userId: string) {
  const persons = await personsOf(userId);
  if (!persons.length) return [];
  const { data, error } = await admin.from("person_attendances")
    .select(
      "person_id, status, duty_state, attendance:attendance_id!inner(id, tenantId, date, start_time, end_time, deadline, " +
        "place, typeInfo, duration_days, archived, type:type_id(name, start_time, end_time, all_day, duration_days, " +
        "available_statuses, registration_fields, duty_mode), tenant:tenantId(shortName, longName, absence_reasons, late_reasons))",
    )
    .in("person_id", persons.map((p) => p.id))
    .in("attendance.tenantId", persons.map((p) => p.tenantId))
    .gte("attendance.date", dayFromToday(-DAYS_BACK))
    .lte("attendance.date", dayFromToday(DAYS_AHEAD));
  if (error) throw error;
  return nextEvents(ownRows(data ?? [], persons));
}

async function answer(userId: string, body: Record<string, unknown>): Promise<Response> {
  const attendanceId = Number(body.attendanceId);
  const wanted = (["present", "late", "excused"] as SelfStatus[]).find((s) => s === body.answer);
  if (!Number.isSafeInteger(attendanceId) || attendanceId <= 0 || !wanted) return json({ error: "bad_request" }, 400);

  const persons = await personsOf(userId);
  const loaded = await loadAttendanceRules(admin, attendanceId, persons.map((p) => p.tenantId));
  const person = persons.find((p) => p.tenantId === Number(loaded?.a.tenantId));
  if (!loaded || !person) return json({ ok: false, error: "not_invited" }, 404);

  const { data: att, error } = await admin.from("attendance")
    .select("type:type_id(duty_mode, registration_fields)")
    .eq("id", attendanceId).eq("tenantId", person.tenantId).maybeSingle();
  if (error) throw error;
  if (answeredInApp(att?.type)) return json({ ok: false, error: "app_only" }, 409);

  // The widget only offers the group's own reasons, so no free text is accepted.
  const reason = pickedReason(loaded.a, wanted, body.reason);
  if (reason === null) return json({ ok: false, error: "reason_required" }, 400);
  const result = await applySelfStatus(admin, loaded, person.id, wanted, reason, "[next-event-widget]");
  return json({ ok: result.ok, error: result.error }, result.ok ? 200 : 409);
}

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS_HEADERS, "Content-Type": "application/json", "Cache-Control": "no-store" },
  });
}
