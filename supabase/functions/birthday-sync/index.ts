// birthday-sync: daily birthday notification (cron 08:00 Europe/Berlin).
// Taken over from FECGSpeyer/attendance (state 7236367) and hardened:
//   - recipients.ts: the list of a tenant's birthdays goes to its active
//     (not archived) members with the switch on, except Beobachter and
//     applicants (as in the old app); a birthday person only gets the own
//     wish; unconfirmed applicants appear nowhere.
//   - guard.ts: POST only, with the cron secret header (x-cron-secret =
//     Function secret BIRTHDAY_CRON_SECRET) or the service role key; one
//     notification per tenant, recipient and day (birthday_notifications_sent,
//     supabase/sql/birthday_sync_guard.sql).
//   - logs and responses of this file only carry counters, never names,
//     ages or ids (the copied _shared modules log token row ids and error
//     codes/bodies of FCM and the DB, no names or ages).
//   - paging.ts: every read of tenantUsers, player and the RPC is paged by
//     id (keyset, 1000 rows), PostgREST max_rows cuts larger responses
//     silently.
//   - only well-formed UUIDs go into `.in(...)` (recipients.ts uuidsOnly), so
//     one broken id cannot fail a query with 22P02 for every tenant; only
//     confirmed player rows (pending false) count as active.
// Tests: recipients.test.ts, guard.test.ts, paging.test.ts (node --test) and
// `deno check` of this folder and _shared, both in CI.
// The `_shared` modules (send-push, log-notification, i18n, server-texts)
// are copies of FECGSpeyer/attendance a6099c6, changed only in importing
// supabase-js from npm: (as here) and timeouts on the Google requests of
// send-push, so it is deployed from this repo. Order (nothing else calls it, so a gap only delays one day):
//   1. generate a secret (>= 16 chars, e.g. `openssl rand -hex 32`),
//   2. `supabase secrets set BIRTHDAY_CRON_SECRET=<secret>` and
//      `select vault.create_secret('<secret>', 'birthday_cron_secret');`,
//   3. run supabase/sql/birthday_sync_guard.sql (table + cron job + daily
//      clean-up of rows older than 30 days) and
//      supabase/sql/select_todays_birthdays.sql (RPC without applicants,
//      service role only; check queries at its end),
//   4. `supabase functions deploy birthday-sync --project-ref <ref>` from
//      this repo (uses the project secrets TELEGRAM_BOT_TOKEN and
//      FIREBASE_SERVICE_ACCOUNT like the old deployment), then remove
//      supabase/functions/birthday-sync from the old repo, so a deploy there
//      cannot bring the old version back,
//   5. after the next run: `select status_code from net._http_response
//      order by id desc limit 5` shows 200, not 401.
// Setup type definitions for built-in Supabase Runtime APIs
import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { Telegraf } from 'npm:telegraf@4.16.3';
import { createClient, type SupabaseClient } from 'npm:@supabase/supabase-js@2';
import { sendPushToUser } from '../_shared/send-push.ts';
import { logNotification } from '../_shared/log-notification.ts';
import { intlLocale, Lang, normalizeLang, t } from '../_shared/i18n.ts';
import {
  type BirthdayPlayerLink,
  type BirthdayTenantUser,
  birthdayRecipients,
  birthdaysOfTenant,
  normalizeId,
  uuidsOnly,
} from './recipients.ts';
import { berlinDay, checkCaller, claimedOnly, SentClaim } from './guard.ts';
import { fetchAllPages, PAGE_SIZE, PagingError } from './paging.ts';

console.info('server started');
// Set by the Edge Runtime; without them no client can be built, so every
// call answers 500 with this log line instead of failing on first use.
const SUPABASE_URL = Deno.env.get('SUPABASE_URL') ?? '';
const SERVICE_ROLE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '';
const supabase = SUPABASE_URL && SERVICE_ROLE_KEY
  ? createClient(SUPABASE_URL, SERVICE_ROLE_KEY, { auth: { persistSession: false, autoRefreshToken: false } })
  : null;
if (!supabase) console.error('[birthday-sync] SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY missing');

// The roles that get the list (recipients.ts BIRTHDAY_LIST_ROLES, kept equal by a test).
const LIST_ROLES = [1, 2, 4, 5, 6, 8, 9];
const SENT_TABLE = 'birthday_notifications_sent';

/// A failed step; the message is only the step name (no DB details leave).
class StepError extends Error {}

/// Logs a DB error without its details (they may contain ids or values).
const fail = (step: string, error: { code?: string } | null): never => {
  console.error(`[birthday-sync] ${step} failed code=${error?.code ?? 'unknown'}`);
  throw new StepError(step);
};

/// All rows of a query, read by id in pages of PAGE_SIZE (PostgREST max_rows
/// cuts larger responses silently, see paging.ts); a failed page fails [step].
const allRows = async <R extends { id: number | string }>(
  step: string,
  fetchPage: (afterId: number) => PromiseLike<{ data: R[] | null; error: { code?: string } | null }>,
): Promise<R[]> => {
  try {
    return await fetchAllPages(fetchPage);
  } catch (e) {
    if (e instanceof PagingError) fail(step, e.error);
    throw e;
  }
};

/// Lists of ids in chunks: a single `.in(...)` over hundreds of UUIDs pushes
/// the PostgREST GET URL past its size limit ("error sending request").
const ID_CHUNK = 100;

/// Recipients of one tenant that are sent to at the same time.
const SEND_CONCURRENCY = 6;

/// Runs [worker] for every item, at most [limit] at a time.
const inPool = async <T>(items: T[], limit: number, worker: (item: T) => Promise<void>): Promise<void> => {
  let next = 0;
  const lanes = Array.from({ length: Math.min(limit, items.length) }, async () => {
    while (next < items.length) await worker(items[next++]);
  });
  await Promise.all(lanes);
};
const chunked = <T>(list: T[]): T[][] => {
  const out: T[][] = [];
  for (let i = 0; i < list.length; i += ID_CHUNK) out.push(list.slice(i, i + ID_CHUNK));
  return out;
};

/// Rows of the untyped client (paged reads always select the id).
type TenantUserRow = { id: number } & BirthdayTenantUser;
type PlayerRow = { id: number } & BirthdayPlayerLink;

/// A row of select_todays_birthdays (+ pending, set here).
interface TodayBirthday {
  id: number;
  firstName: string;
  lastName: string;
  birthday: string;
  tenantId: number;
  appId: string | null;
  pending?: boolean;
}

interface Stats {
  birthdays: number;
  tenants: number;
  recipients: number;
  alreadySent: number;
  sent: number;
  failed: number;
}

const getBirthdays = async (supabase: SupabaseClient): Promise<Stats> => {
  const startedAt = Date.now();
  const stats: Stats = { birthdays: 0, tenants: 0, recipients: 0, alreadySent: 0, sent: 0, failed: 0 };

  // "Today" is always evaluated in Europe/Berlin so the cron's wall-clock
  // intent (08:00 Berlin) matches the date we compare against, regardless
  // of the runtime's tz (Edge Functions run in UTC).
  const day = berlinDay();
  const [todayYear, todayMonth, todayDay] = day.split('-').map(Number);

  // Filter month+day server-side via the select_todays_birthdays RPC
  // (supabase/sql/select_todays_birthdays.sql; its rows count against
  // max_rows too, so they are paged as well).
  const rawBirthdays = await allRows<TodayBirthday>('birthdays', (afterId) => supabase
    .rpc('select_todays_birthdays', { p_month: todayMonth, p_day: todayDay })
    .gt('id', afterId)
    .order('id')
    .limit(PAGE_SIZE));
  if (!rawBirthdays.length) {
    console.log('[birthday-sync] no birthdays today');
    return stats;
  }

  // Unconfirmed applicants (player.pending not false, like the people list
  // of Heute) appear in no list and get no wish.
  const rawTenantIds: number[] = [...new Set(rawBirthdays.map((b) => Number(b.tenantId)))]
    .filter((id) => Number.isSafeInteger(id));
  const pendingIds = new Set<number>();
  for (const chunk of chunked(rawBirthdays.map((b) => b.id))) {
    const { data, error } = await supabase
      .from('player')
      .select('id')
      .in('tenantId', rawTenantIds)
      .in('id', chunk)
      .not('pending', 'is', false);
    if (error) fail('pending', error);
    for (const p of data ?? []) pendingIds.add(Number(p.id));
  }
  const todaysBirthdays: TodayBirthday[] = rawBirthdays
    .map((b) => ({ ...b, pending: pendingIds.has(Number(b.id)) }))
    .filter((b) => !b.pending && rawTenantIds.includes(Number(b.tenantId)));
  stats.birthdays = todaysBirthdays.length;
  if (!todaysBirthdays.length) return stats;

  const tenantIds: number[] = [...new Set(todaysBirthdays.map((b) => Number(b.tenantId)))];
  stats.tenants = tenantIds.length;

  // The members of these tenants that may get the list …
  const leadRows = await allRows<TenantUserRow>('leads', (afterId) => supabase
    .from('tenantUsers')
    .select('id, userId, tenantId, role')
    .in('tenantId', tenantIds)
    .in('role', LIST_ROLES)
    .gt('id', afterId)
    .order('id')
    .limit(PAGE_SIZE));

  // … and the memberships of today's birthday persons (the own wish). Only
  // well-formed UUIDs go into `.in(...)` (uuidsOnly): a broken appId would
  // fail the query with 22P02 and stop the run for every tenant.
  const birthdayAppIds = uuidsOnly(todaysBirthdays.map((b) => b.appId));
  const memberRows: TenantUserRow[] = [];
  for (const chunk of chunked(birthdayAppIds.ids)) {
    memberRows.push(...await allRows<TenantUserRow>('members', (afterId) => supabase
      .from('tenantUsers')
      .select('id, userId, tenantId, role')
      .in('tenantId', tenantIds)
      .in('userId', chunk)
      .gt('id', afterId)
      .order('id')
      .limit(PAGE_SIZE)));
  }
  const tenantUsers = [...leadRows, ...memberRows];
  if (!tenantUsers.length) return stats;

  // Strip all whitespace and lowercase (normalizeId) to guard against UUIDs
  // stored with embedded newlines/spaces, then keep only well-formed UUIDs
  // (uuidsOnly): a row without or with a broken user id is skipped, it never
  // fails a query with 22P02 and so never stops the run.
  const recipientIds = uuidsOnly(tenantUsers.map((tu) => tu.userId));
  const userIds = recipientIds.ids;
  const droppedIds = birthdayAppIds.dropped + recipientIds.dropped;
  if (droppedIds) console.warn(`[birthday-sync] skipped malformed ids=${droppedIds}`);

  // player rows for the archive state (recipients.ts archivedAccounts):
  // every archived row of these tenants, matched in JS after normalizing the
  // appId (a stored appId with stray whitespace must not slip through), plus
  // the active, confirmed rows (pending false) of the recipient accounts: an
  // unconfirmed application never makes an archived former lead active. A
  // missed active row only drops a recipient (fails closed).
  const players: PlayerRow[] = await allRows<PlayerRow>('archived', (afterId) => supabase
    .from('player')
    .select('id, tenantId, appId, left')
    .in('tenantId', tenantIds)
    .not('left', 'is', null)
    .not('appId', 'is', null)
    .gt('id', afterId)
    .order('id')
    .limit(PAGE_SIZE));
  for (const chunk of chunked(userIds)) {
    players.push(...await allRows<PlayerRow>('players', (afterId) => supabase
      .from('player')
      .select('id, tenantId, appId, left, pending')
      .in('tenantId', tenantIds)
      .in('appId', chunk)
      .is('left', null)
      .eq('pending', false)
      .gt('id', afterId)
      .order('id')
      .limit(PAGE_SIZE)));
  }

  const allNotifications: any[] = [];
  for (const chunk of chunked(userIds)) {
    const { data, error } = await supabase
      .from('notifications')
      // `*` and no birthdays filter: a group may have its own switch
      // (tenant_settings, possibly not migrated yet); see wantsBirthdays.
      .select('*')
      .eq('enabled', true)
      .in('id', chunk); // id is the key: at most ID_CHUNK rows
    if (error) fail('configs', error);
    allNotifications.push(...(data ?? []));
  }
  if (!allNotifications.length) {
    console.log('[birthday-sync] no users with birthday notifications enabled');
    return stats;
  }

  const getAge = (birthday: string): number | null => {
    const d = new Date(birthday);
    if (isNaN(d.getTime())) return null;
    // The calendar day in Europe/Berlin, like the RPC and the app ("Heute"):
    // some birthdays are stored as midnight German time (23:00 UTC the day before).
    const [birthYear, birthMonth, birthDay] = berlinDay(d).split('-').map(Number);
    let age = todayYear - birthYear;
    if (todayMonth < birthMonth || (todayMonth === birthMonth && todayDay < birthDay)) age--;
    return age;
  };

  const ageLabel = (age: number | null): string => age !== null ? ` (${age})` : '';

  // "Heute hat A (30) Geburtstag." / "Heute haben A (30) und B (25) Geburtstag."
  const birthdayMessage = (bs: TodayBirthday[], lang: Lang): string => {
    const names = bs.map((p) => `${p.firstName} ${p.lastName}${ageLabel(getAge(p.birthday))}`);
    const list = new Intl.ListFormat(intlLocale(lang), { style: 'long', type: 'conjunction' }).format(names);
    return t(lang, names.length === 1 ? 'birthday.todayOne' : 'birthday.todayMany', { names: list });
  };

  const telegramToken = Deno.env.get('TELEGRAM_BOT_TOKEN');
  const telegraf = telegramToken ? new Telegraf(telegramToken) : null;

  for (const tenantId of tenantIds) {
    const tenantBirthdays = birthdaysOfTenant(todaysBirthdays, tenantId);

    // Only active members of exactly this tenant in a list role get its
    // list; a birthday person only the own wish (see recipients.ts).
    const recipients = birthdayRecipients({
      tenantId,
      tenantUsers,
      birthdays: tenantBirthdays,
      players,
      configs: allNotifications,
    });
    if (!recipients.length) continue;
    stats.recipients += recipients.length;

    const claimOf = (r: (typeof recipients)[number]): SentClaim => ({
      tenant_id: tenantId,
      user_id: normalizeId(r.config.id),
      day,
    });

    // Several recipients at once (SEND_CONCURRENCY): one after the other, a
    // tenant with many members could outlast the cron call's 60 s timeout.
    const sendOne = async (recipient: (typeof recipients)[number]): Promise<void> => {
      // Claim (tenant, user, day) right before sending: an existing row was
      // sent earlier today and is skipped (a second call never sends again;
      // a run that dies midway only loses the ones being sent).
      const claim = claimOf(recipient);
      const { data: inserted, error: claimError } = await supabase
        .from(SENT_TABLE)
        .upsert(claim, { onConflict: 'tenant_id,user_id,day', ignoreDuplicates: true })
        .select('tenant_id, user_id, day');
      if (claimError) fail('claim', claimError);
      if (claimedOnly([recipient], claimOf, (inserted ?? []) as SentClaim[]).length === 0) {
        stats.alreadySent++;
        return;
      }

      const user = recipient.config;
      // A birthday person gets a personalized wish, the others the list
      const lang = normalizeLang(user.language);
      const title = t(lang, 'birthday.title');
      let userMessage: string;
      if (recipient.kind === 'self') {
        const selfAge = recipient.entry ? getAge(recipient.entry.birthday) : null;
        userMessage = t(lang, selfAge !== null ? 'birthday.selfAge' : 'birthday.self', { age: selfAge });
      } else {
        userMessage = birthdayMessage(tenantBirthdays, lang);
      }

      const parallelMode = !!user.push_and_telegram && !!user.push_enabled && !!user.telegram_chat_id;

      let pushSent = 0;
      let telegramSent = false;

      if (user.push_enabled) {
        try {
          pushSent = await sendPushToUser(supabase, claim.user_id, {
            title,
            body: userMessage,
            data: { type: 'birthday', tenantId: String(tenantId) },
          });
        } catch (e) {
          console.error(`[birthday-sync] push failed (${(e as Error)?.name ?? 'error'})`);
        }
      }

      if (telegraf && user.telegram_chat_id && (parallelMode || pushSent === 0)) {
        try {
          await telegraf.telegram.sendMessage(user.telegram_chat_id, userMessage);
          telegramSent = true;
        } catch (e) {
          console.error(`[birthday-sync] telegram failed (${(e as Error)?.name ?? 'error'})`);
        }
      }

      if (pushSent > 0 || telegramSent) {
        stats.sent++;
        const channels: string[] = [];
        if (pushSent > 0) channels.push('push');
        if (telegramSent) channels.push('telegram');
        await logNotification(supabase, {
          userId: claim.user_id,
          tenantId,
          type: 'birthday',
          title,
          body: userMessage,
          channels,
          data: { type: 'birthday', tenantId: String(tenantId) },
          read: true,
        });
      } else {
        // Nothing went out: release the claim so a later run may retry today.
        stats.failed++;
        const { error } = await supabase
          .from(SENT_TABLE)
          .delete()
          .eq('tenant_id', claim.tenant_id)
          .eq('user_id', claim.user_id)
          .eq('day', claim.day);
        if (error) console.error(`[birthday-sync] release claim failed code=${error.code ?? 'unknown'}`);
      }
    };
    await inPool(recipients, SEND_CONCURRENCY, sendOne);
  }

  console.log(`[birthday-sync] done birthdays=${stats.birthdays} tenants=${stats.tenants} recipients=${stats.recipients} alreadySent=${stats.alreadySent} sent=${stats.sent} failed=${stats.failed} elapsedMs=${Date.now() - startedAt}`);
  return stats;
};

const json = (body: unknown, status = 200): Response =>
  new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } });

Deno.serve(async (req) => {
  // Only the cron job (x-cron-secret) or the service role may run it: the
  // gateway's verify_jwt also lets the public anon key and user JWTs through.
  const caller = checkCaller(req.method, (name) => req.headers.get(name), {
    cronSecret: Deno.env.get('BIRTHDAY_CRON_SECRET'),
    serviceRoleKey: Deno.env.get('SUPABASE_SERVICE_ROLE_KEY'),
  });
  if (!caller.ok) {
    if ((Deno.env.get('BIRTHDAY_CRON_SECRET') ?? '').length < 16) {
      console.error('[birthday-sync] Function secret BIRTHDAY_CRON_SECRET missing or shorter than 16 characters – the cron job is refused');
    }
    console.warn(`[birthday-sync] refused caller status=${caller.status}`);
    return json({ error: caller.status === 405 ? 'method not allowed' : 'unauthorized' }, caller.status);
  }
  if (!supabase) return json({ error: 'birthday notifications failed' }, 500);
  try {
    const stats = await getBirthdays(supabase);
    return json({ ok: true, ...stats });
  } catch (error) {
    if (!(error instanceof StepError)) {
      console.error(`[birthday-sync] fatal (${(error as Error)?.name ?? 'error'})`);
    }
    return json({ error: 'birthday notifications failed' }, 500);
  }
});
