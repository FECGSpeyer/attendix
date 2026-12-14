// birthday-sync: daily birthday notification (cron 08:00 Europe/Berlin).
// Taken over from FECGSpeyer/attendance (state 7236367) and hardened:
//   - recipients.ts: the list of a tenant's birthdays only goes to its active
//     (not archived) Admins/Verantwortliche; a birthday person only gets the
//     own wish; unconfirmed applicants appear nowhere.
//   - guard.ts: POST only, with the cron secret header (x-cron-secret =
//     Function secret BIRTHDAY_CRON_SECRET) or the service role key; one
//     notification per tenant, recipient and day (birthday_notifications_sent,
//     supabase/sql/birthday_sync_guard.sql).
//   - logs and responses only carry counters, never names, ages or ids.
// Tests: recipients.test.ts, guard.test.ts (node --test, run in CI).
// It needs the `_shared` modules of the old repo, so it is still deployed from
// there. Order (nothing else calls it, so a gap only delays one day):
//   1. generate a secret (>= 16 chars, e.g. `openssl rand -hex 32`),
//   2. `supabase secrets set BIRTHDAY_CRON_SECRET=<secret>` and
//      `select vault.create_secret('<secret>', 'birthday_cron_secret');`,
//   3. run supabase/sql/birthday_sync_guard.sql (table + cron job),
//   4. copy index.ts, recipients.ts and guard.ts to
//      supabase/functions/birthday-sync/ there and
//      `supabase functions deploy birthday-sync`,
//   5. after the next run: `select status_code from net._http_response
//      order by id desc limit 5` shows 200, not 401.
// Setup type definitions for built-in Supabase Runtime APIs
import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { Telegraf } from 'npm:telegraf@4.16.3';
import { createClient } from 'npm:@supabase/supabase-js@2';
import { sendPushToUser } from '../_shared/send-push.ts';
import { logNotification } from '../_shared/log-notification.ts';
import { intlLocale, Lang, normalizeLang, t } from '../_shared/i18n.ts';
import { birthdayRecipients, birthdaysOfTenant, normalizeId } from './recipients.ts';
import { berlinDay, checkCaller, claimedOnly, SentClaim } from './guard.ts';

console.info('server started');
const supabase = createClient(Deno.env.get('SUPABASE_URL'), Deno.env.get('SUPABASE_SERVICE_ROLE_KEY'));

const LEAD_ROLES = [1, 5]; // ADMIN, RESPONSIBLE – the only roles that get the list
const SENT_TABLE = 'birthday_notifications_sent';

/// A failed step; the message is only the step name (no DB details leave).
class StepError extends Error {}

/// Logs a DB error without its details (they may contain ids or values).
const fail = (step: string, error: { code?: string } | null): never => {
  console.error(`[birthday-sync] ${step} failed code=${error?.code ?? 'unknown'}`);
  throw new StepError(step);
};

/// Lists of ids in chunks: a single `.in(...)` over hundreds of UUIDs pushes
/// the PostgREST GET URL past its size limit ("error sending request").
const ID_CHUNK = 100;
const chunked = <T>(list: T[]): T[][] => {
  const out: T[][] = [];
  for (let i = 0; i < list.length; i += ID_CHUNK) out.push(list.slice(i, i + ID_CHUNK));
  return out;
};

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

const getBirthdays = async (): Promise<Stats> => {
  const startedAt = Date.now();
  const stats: Stats = { birthdays: 0, tenants: 0, recipients: 0, alreadySent: 0, sent: 0, failed: 0 };

  // "Today" is always evaluated in Europe/Berlin so the cron's wall-clock
  // intent (08:00 Berlin) matches the date we compare against, regardless
  // of the runtime's tz (Edge Functions run in UTC).
  const day = berlinDay();
  const [todayYear, todayMonth, todayDay] = day.split('-').map(Number);

  // Filter month+day server-side via the select_todays_birthdays RPC
  // (supabase/sql/add_select_todays_birthdays.sql in the old repo).
  const { data: birthdayRows, error: birthdaysError } = await supabase
    .rpc('select_todays_birthdays', { p_month: todayMonth, p_day: todayDay });
  if (birthdaysError) fail('birthdays', birthdaysError);
  const rawBirthdays = (birthdayRows ?? []) as TodayBirthday[];
  if (!rawBirthdays.length) {
    console.log('[birthday-sync] no birthdays today');
    return stats;
  }

  // Unconfirmed applicants (player.pending not false, like the people list
  // of Heute) appear in no list and get no wish.
  const rawTenantIds: number[] = [...new Set(rawBirthdays.map((b) => Number(b.tenantId)))];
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
    .filter((b) => !b.pending);
  stats.birthdays = todaysBirthdays.length;
  if (!todaysBirthdays.length) return stats;

  const tenantIds: number[] = [...new Set(todaysBirthdays.map((b) => Number(b.tenantId)))];
  stats.tenants = tenantIds.length;

  // Only the leads of these tenants (the list) …
  const { data: leadRows, error: leadError } = await supabase
    .from('tenantUsers')
    .select('userId, tenantId, role')
    .in('tenantId', tenantIds)
    .in('role', LEAD_ROLES)
    .range(0, 4999); // guard against PostgREST's 1000-row default
  if (leadError) fail('leads', leadError);
  if ((leadRows?.length ?? 0) >= 4900) console.warn('[birthday-sync] lead rows approaching the 5000-row range cap');

  // … and the memberships of today's birthday persons (the own wish).
  const birthdayAppIds: string[] = [...new Set(todaysBirthdays
    .map((b) => (b.appId ? normalizeId(b.appId) : ''))
    .filter((id) => id))];
  const memberRows: any[] = [];
  for (const chunk of chunked(birthdayAppIds)) {
    const { data, error } = await supabase
      .from('tenantUsers')
      .select('userId, tenantId, role')
      .in('tenantId', tenantIds)
      .in('userId', chunk);
    if (error) fail('members', error);
    memberRows.push(...(data ?? []));
  }
  const tenantUsers = [...(leadRows ?? []), ...memberRows];
  if (!tenantUsers.length) return stats;

  // Strip all whitespace to guard against UUIDs stored with embedded
  // newlines/spaces that cause 22P02 from PostgREST.
  const userIds = [...new Set(tenantUsers.map((tu) => normalizeId(String(tu.userId))).filter((id) => id))];

  // player rows for the archive state (recipients.ts archivedAccounts):
  // every archived row of these tenants, matched in JS after normalizing the
  // appId (a stored appId with stray whitespace must not slip through), plus
  // the active rows of the recipient accounts. A missed active row only
  // drops a recipient (fails closed).
  const players: any[] = [];
  {
    const { data, error } = await supabase
      .from('player')
      .select('tenantId, appId, left')
      .in('tenantId', tenantIds)
      .not('left', 'is', null)
      .not('appId', 'is', null)
      .range(0, 9999);
    if (error) fail('archived', error);
    if ((data?.length ?? 0) >= 9900) console.warn('[birthday-sync] archived rows approaching the 10000-row range cap');
    players.push(...(data ?? []));
  }
  for (const chunk of chunked(userIds)) {
    const { data, error } = await supabase
      .from('player')
      .select('tenantId, appId, left')
      .in('tenantId', tenantIds)
      .in('appId', chunk)
      .is('left', null)
      .range(0, 4999);
    if (error) fail('players', error);
    players.push(...(data ?? []));
  }

  const allNotifications: any[] = [];
  for (const chunk of chunked(userIds)) {
    const { data, error } = await supabase
      .from('notifications')
      .select('id, enabled, birthdays, telegram_chat_id, push_enabled, push_and_telegram, enabled_tenants, language')
      .eq('enabled', true)
      .eq('birthdays', true)
      .in('id', chunk)
      .range(0, 4999); // guard against PostgREST's 1000-row default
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
    const birthMonth = d.getUTCMonth() + 1;
    const birthDay = d.getUTCDate();
    let age = todayYear - d.getUTCFullYear();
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

    // Only active Admins/Verantwortliche of exactly this tenant get its list;
    // other members only their own birthday wish (see recipients.ts).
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

    for (const recipient of recipients) {
      // Claim (tenant, user, day) right before sending: an existing row was
      // sent earlier today and is skipped (a second call never sends again;
      // a run that dies midway only loses the one being sent).
      const claim = claimOf(recipient);
      const { data: inserted, error: claimError } = await supabase
        .from(SENT_TABLE)
        .upsert(claim, { onConflict: 'tenant_id,user_id,day', ignoreDuplicates: true })
        .select('tenant_id, user_id, day');
      if (claimError) fail('claim', claimError);
      if (claimedOnly([recipient], claimOf, (inserted ?? []) as SentClaim[]).length === 0) {
        stats.alreadySent++;
        continue;
      }

      const user = recipient.config;
      // A birthday person gets a personalized wish, only Admins/Verantwortliche the list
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
          pushSent = await sendPushToUser(supabase, user.id, {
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
          userId: user.id,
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
    }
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
  try {
    const stats = await getBirthdays();
    return json({ ok: true, ...stats });
  } catch (error) {
    if (!(error instanceof StepError)) {
      console.error(`[birthday-sync] fatal (${(error as Error)?.name ?? 'error'})`);
    }
    return json({ error: 'birthday notifications failed' }, 500);
  }
});
