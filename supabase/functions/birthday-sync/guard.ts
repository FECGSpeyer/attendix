// Caller check and "already sent today" bookkeeping of birthday-sync (pure,
// no imports, so it can be tested with `node --test`, see guard.test.ts).

/// Header the cron job sends (value: Function secret BIRTHDAY_CRON_SECRET).
export const CRON_SECRET_HEADER = 'x-cron-secret';

/// Compares two strings without returning early on the first difference.
export function safeEqual(a: string, b: string): boolean {
  let diff = a.length ^ b.length;
  const n = Math.max(a.length, b.length);
  for (let i = 0; i < n; i++) {
    diff |= (a.charCodeAt(i) || 0) ^ (b.charCodeAt(i) || 0);
  }
  return diff === 0;
}

export interface CallerSecrets {
  /// BIRTHDAY_CRON_SECRET (empty/undefined = not configured).
  cronSecret?: string | null;
  /// SUPABASE_SERVICE_ROLE_KEY.
  serviceRoleKey?: string | null;
}

export type CallerCheck =
  | { ok: true; via: 'cron-secret' | 'service-role' }
  | { ok: false; status: 401 | 405 };

/// Only POST, and only with the cron secret header or the service role key
/// as Bearer token. The anon key or a user JWT (which the gateway's
/// verify_jwt lets through) is refused. Missing secrets never match.
export function checkCaller(
  method: string,
  header: (name: string) => string | null,
  secrets: CallerSecrets,
): CallerCheck {
  if (method.toUpperCase() !== 'POST') return { ok: false, status: 405 };

  const cronSecret = secrets.cronSecret ?? '';
  const sent = header(CRON_SECRET_HEADER) ?? '';
  if (cronSecret.length >= 16 && sent && safeEqual(sent, cronSecret)) {
    return { ok: true, via: 'cron-secret' };
  }

  const serviceRoleKey = secrets.serviceRoleKey ?? '';
  const auth = header('authorization') ?? '';
  const bearer = auth.toLowerCase().startsWith('bearer ') ? auth.slice(7).trim() : '';
  if (serviceRoleKey.length >= 16 && bearer && safeEqual(bearer, serviceRoleKey)) {
    return { ok: true, via: 'service-role' };
  }
  return { ok: false, status: 401 };
}

/// Today's date in Europe/Berlin as YYYY-MM-DD (the cron's wall-clock day).
export function berlinDay(now: Date = new Date()): string {
  const parts = Object.fromEntries(
    new Intl.DateTimeFormat('en-CA', {
      timeZone: 'Europe/Berlin',
      year: 'numeric', month: '2-digit', day: '2-digit',
    }).formatToParts(now).map((p) => [p.type, p.value]),
  );
  return `${parts.year}-${parts.month}-${parts.day}`;
}

/// One row of `birthday_notifications_sent` (see supabase/sql/birthday_sync_guard.sql).
export interface SentClaim {
  tenant_id: number;
  user_id: string;
  day: string;
}

/// Key of a claim (tenant, user, day).
export const claimKey = (c: SentClaim): string => `${Number(c.tenant_id)}|${c.user_id}|${c.day}`;

/// The recipients whose claim was inserted now (rows that already existed –
/// sent earlier today – are not returned by the insert and are skipped).
export function claimedOnly<R>(
  recipients: R[],
  claimOf: (r: R) => SentClaim,
  inserted: SentClaim[],
): R[] {
  const won = new Set(inserted.map(claimKey));
  return recipients.filter((r) => won.has(claimKey(claimOf(r))));
}
