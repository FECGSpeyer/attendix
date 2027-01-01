import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Source checks of the Edge Function birthday-sync: the birthday list of a
/// tenant only goes to active members of exactly that tenant (no Beobachter,
/// no applicants),
/// only the cron job / service role may run it, once per day, and no personal
/// data lands in logs or responses. The behaviour itself is covered by
/// `supabase/functions/birthday-sync/recipients.test.ts`, `guard.test.ts` and
/// `paging.test.ts`
/// (`node --experimental-strip-types --test …` and `deno check`, CI job
/// "Analyze").
void main() {
  final fn = File('supabase/functions/birthday-sync/index.ts').readAsStringSync();
  final recipients =
      File('supabase/functions/birthday-sync/recipients.ts').readAsStringSync();
  final guard = File('supabase/functions/birthday-sync/guard.ts').readAsStringSync();
  final paging = File('supabase/functions/birthday-sync/paging.ts').readAsStringSync();
  final sql = File('supabase/sql/birthday_sync_guard.sql').readAsStringSync();
  final birthdaysSql = File('supabase/sql/select_todays_birthdays.sql').readAsStringSync();
  final sendPush = File('supabase/functions/_shared/send-push.ts').readAsStringSync();
  final ci = File('.github/workflows/ci.yml').readAsStringSync();

  group('Multi-Tenant Security: birthday notifications', () {
    test('the recipients come from recipients.ts, not from tenant membership alone', () {
      expect(fn, contains("from './recipients.ts'"));
      expect(fn, contains('birthdayRecipients({'));
      expect(fn, contains('await inPool(recipients, SEND_CONCURRENCY, sendOne);'));
      // The old filter (every member of the tenant) is gone.
      expect(fn, isNot(contains('tenantUserIds.includes(nd.id)')));
      expect(fn, isNot(contains('.neq("role", 3)')));
    });

    test('only list roles are loaded for the list, other roles only for their own wish', () {
      expect(fn, contains('const LIST_ROLES = [1, 2, 4, 5, 6, 8, 9];'));
      expect(fn, contains(".in('role', LIST_ROLES)"));
      expect(fn, contains(".in('userId', chunk)"));
    });

    test('members get the list (not Beobachter, applicants, none), birthday persons only their own wish', () {
      // Same roles in index.ts (loading) and recipients.ts (deciding).
      expect(recipients, contains('export const BIRTHDAY_LIST_ROLES = [1, 2, 4, 5, 6, 8, 9];'));
      // Own wish by allowlist: Beobachter, Eltern, applicants, unknown roles get none.
      expect(recipients, contains('export const WISH_ROLES = [1, 2, 4, 5, 8, 9];'));
      expect(recipients, contains('if (WISH_ROLES.includes(role) && birthdayByAppId.has(userId)) wishes.add(userId);'));
      expect(recipients, isNot(contains('NO_WISH_ROLES')));
      expect(recipients, contains('if (Number(tu.tenantId) !== tenant) continue;'));
      expect(recipients, contains('Number(b.tenantId) === tenant && b.pending !== true'));
      expect(recipients, contains('if (BIRTHDAY_LIST_ROLES.includes(role)) leads.add(userId);'));
      expect(recipients, contains('} else if (leads.has(userId) && !birthdayByAppId.has(userId) && birthdays.length > 0) {'));
    });

    test('archived (handed over) members of the tenant are left out', () {
      expect(recipients, contains('export function archivedAccounts('));
      expect(recipients, contains('if (!userId || archived.has(userId)) continue;'));
      expect(fn, contains(".select('id, tenantId, appId, left')"));
      // Archived rows are loaded per tenant (not per appId), so a stored appId
      // with whitespace cannot hide an archived former lead.
      expect(fn, contains(".not('left', 'is', null)"));
    });

    test('an unconfirmed application never makes an archived former lead active', () {
      // Only confirmed rows (pending false) are loaded as active …
      expect(fn, contains(".select('id, tenantId, appId, left, pending')"));
      final active = fn.indexOf(".is('left', null)");
      expect(active, greaterThan(0));
      expect(fn.indexOf(".eq('pending', false)", active), greaterThan(active));
      // … and recipients.ts counts a row as active only when pending is false.
      expect(recipients, contains('else if (p.pending === false) active.add(appId);'));
      expect(recipients, isNot(contains('if (p.left == null) active.add(appId);')));
    });

    test('only well-formed UUIDs go into .in() filters (no 22P02 for the whole run)', () {
      expect(recipients, contains('export function uuidsOnly('));
      expect(recipients, contains('if (isUuid(id)) out.add(id);'));
      expect(fn, contains('uuidsOnly(todaysBirthdays.map((b) => b.appId))'));
      expect(fn, contains('uuidsOnly(tenantUsers.map((tu) => tu.userId))'));
      expect(fn, contains('for (const chunk of chunked(birthdayAppIds.ids))'));
      // userIds (members' appId, notifications id) come only from uuidsOnly.
      expect(fn, contains('const userIds = recipientIds.ids;'));
      expect(fn, isNot(contains('.filter((id) => id))]')));
    });

    test('unconfirmed applicants are dropped before anything is sent', () {
      expect(fn, contains(".not('pending', 'is', false)"));
    });

    test('list or own wish is decided by recipients.ts, not again in index.ts', () {
      expect(fn, contains("if (recipient.kind === 'self') {"));
      expect(fn, isNot(contains('tenantBirthdays.find(')));
    });

    test('only the recipients of recipients.ts are sent to', () {
      // One send path each, inside the loop over the recipients, after the claim.
      final loop = fn.indexOf('const sendOne = async (recipient');
      final claim = fn.indexOf('.from(SENT_TABLE)', loop);
      expect(claim, greaterThan(loop));
      for (final send in ['sendPushToUser(supabase', 'telegram.sendMessage(', 'logNotification(supabase']) {
        expect(send.allMatches(fn).length, 1, reason: send);
        expect(fn.indexOf(send), greaterThan(claim), reason: send);
      }
      expect(fn, isNot(contains('for (const user of allNotifications')));
    });

    test('enabled_tenants = [] is no tenant (as in the app), only null/missing is all', () {
      expect(recipients, contains('if (enabledTenants == null) return true;'));
      expect(recipients, contains('if (!Array.isArray(enabledTenants)) return false;'));
      expect(recipients, contains('if (!tenantEnabled(config.enabled_tenants, tenant)) continue;'));
      expect(recipients, isNot(contains('enabled_tenants.length > 0')));
    });

    test('ids are normalized (whitespace, case) and rows without an id are skipped', () {
      expect(recipients, contains("typeof id === 'string' ? id.replace(/\\s+/g, '').toLowerCase() : ''"));
      expect(recipients, contains('if (!userId || seen.has(userId)) continue;'));
      expect(fn, isNot(contains('normalizeId(String(')));
      // Push and the feed entry go to the normalized id of the claim.
      expect(fn, contains('sendPushToUser(supabase, claim.user_id, {'));
      expect(fn, contains('userId: claim.user_id,'));
    });

    test('no read is cut at PostgREST max_rows: tenantUsers and player are paged', () {
      expect(paging, contains('export const PAGE_SIZE = 1000;'));
      expect(fn, contains("from './paging.ts'"));
      expect(fn, isNot(contains('.range(')));
      for (final step in ["'birthdays'", "'leads'", "'members'", "'archived'", "'players'"]) {
        expect(RegExp('allRows<[A-Za-z]+>\\($step').hasMatch(fn), isTrue, reason: step);
      }
      // Keyset paging by id: a smaller max_rows or rows deleted between pages lose nothing.
      expect(paging, contains('if (!list.length) return rows;'));
      expect(".gt('id', afterId)".allMatches(fn).length, 5);
      expect(".order('id')".allMatches(fn).length, 5);
      expect('.limit(PAGE_SIZE)'.allMatches(fn).length, 5);
      // Every read of tenantUsers is paged, of player all but the pending
      // check (at most ID_CHUNK rows by id).
      final paged = RegExp(r"\(afterId\) => supabase\s*\.from\('(\w+)'\)");
      final pagedTables = paged.allMatches(fn).map((m) => m.group(1)).toList();
      expect(pagedTables.where((t) => t == 'tenantUsers').length, ".from('tenantUsers')".allMatches(fn).length);
      expect(pagedTables.where((t) => t == 'player').length, ".from('player')".allMatches(fn).length - 1);
    });

    test('the queries stay scoped to the tenants with birthdays today', () {
      expect(".in('tenantId', tenantIds)".allMatches(fn).length, 4); // leads, members, archived, active players
      expect(fn, contains(".in('tenantId', rawTenantIds)"));
      expect(fn, contains('birthdaysOfTenant(todaysBirthdays, tenantId)'));
    });
  });

  group('Multi-Tenant Security: birthday-sync caller and logs', () {
    test('only POST with the cron secret or the service role key', () {
      expect(fn, contains('Deno.serve(async (req) => {'));
      expect(fn, contains("cronSecret: Deno.env.get('BIRTHDAY_CRON_SECRET')"));
      final check = fn.indexOf('checkCaller(req.method');
      expect(check, greaterThan(0));
      expect(check, lessThan(fn.indexOf('await getBirthdays(supabase)')));
      expect(guard, contains("if (method.toUpperCase() !== 'POST') return { ok: false, status: 405 };"));
      expect(guard, contains("export const CRON_SECRET_HEADER = 'x-cron-secret';"));
    });

    test('one notification per tenant, recipient and day', () {
      expect(fn, contains("const SENT_TABLE = 'birthday_notifications_sent';"));
      expect(fn, contains("onConflict: 'tenant_id,user_id,day', ignoreDuplicates: true"));
      expect(sql, contains('primary key (tenant_id, user_id, day)'));
      expect(sql, contains('enable row level security'));
      expect(sql, contains("'x-cron-secret'"));
      // Old rows are pruned daily (the check only looks at today).
      expect(sql, contains("'birthday-notifications-sent-prune'"));
      expect(sql, contains('delete from public.birthday_notifications_sent where day < current_date - 30'));
    });

    test('no names, ages, chat ids or user ids in logs, no DB details in responses', () {
      for (final line in fn.split('\n').where((l) => l.contains('console.'))) {
        for (final leak in ['userMessage', 'telegram_chat_id', 'user.id', 'JSON.stringify', 'firstName', ', e)', ', error)']) {
          expect(line, isNot(contains(leak)), reason: line);
        }
      }
      expect(fn, isNot(contains('error?.message')));
      expect(fn, contains("json({ error: 'birthday notifications failed' }, 500)"));
    });

    test('the Edge Function tests and the type check run in CI', () {
      expect(ci, contains("node --experimental-strip-types --test 'supabase/functions/**/*.test.ts'"));
      expect(ci, contains('name: Type-check the Edge Functions'));
      expect(ci, contains('deno check "\${files[@]}"'));
    });

    test('one supabase-js (npm:) for index.ts and _shared, env vars guarded', () {
      for (final f in ['send-push.ts', 'log-notification.ts', 'i18n.ts']) {
        final src = File('supabase/functions/_shared/$f').readAsStringSync();
        expect(src, isNot(contains('esm.sh')), reason: f);
        expect(src, contains("from 'npm:@supabase/supabase-js@2'"), reason: f);
      }
      expect(fn, contains("from 'npm:@supabase/supabase-js@2'"));
      expect(fn, isNot(contains("createClient(Deno.env.get('SUPABASE_URL'), Deno.env.get(")));
      expect(fn, contains("if (!supabase) return json({ error: 'birthday notifications failed' }, 500);"));
    });

    test('select_todays_birthdays: service role only, active and confirmed persons', () {
      expect(birthdaysSql, contains('FROM PUBLIC;'));
      expect(birthdaysSql, contains('FROM anon, authenticated;'));
      expect(birthdaysSql, contains('GRANT EXECUTE ON FUNCTION public.select_todays_birthdays(int, int) TO service_role;'));
      expect(birthdaysSql, contains('WHERE "left" IS NULL'));
      expect(birthdaysSql, contains('AND pending IS FALSE'));
      expect(birthdaysSql, contains('SET search_path = public'));
      expect(birthdaysSql, contains('SECURITY INVOKER'));
      expect(birthdaysSql, isNot(contains('\nSECURITY DEFINER')));
    });

    test('push goes only to the device tokens of the one user', () {
      expect(sendPush, contains(".from('device_tokens')"));
      expect(sendPush, contains(".eq('user_id', userId);"));
      // Exactly one read of device_tokens, and it is filtered by the user.
      expect(".select('id, user_id, token, platform')".allMatches(sendPush).length, 1);
      // Every Google request has a timeout (a hanging call cannot hold the run).
      expect('await fetch('.allMatches(sendPush).length, 3);
      expect('signal: AbortSignal.timeout(FETCH_TIMEOUT_MS)'.allMatches(sendPush).length, 3);
      expect(fn, contains("from '../_shared/send-push.ts'"));
    });
  });
}
