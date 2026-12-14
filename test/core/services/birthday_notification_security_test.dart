import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Source checks of the Edge Function birthday-sync: the birthday list of a
/// tenant only goes to active Admins/Verantwortliche of exactly that tenant,
/// only the cron job / service role may run it, once per day, and no personal
/// data lands in logs or responses. The behaviour itself is covered by
/// `supabase/functions/birthday-sync/recipients.test.ts` and `guard.test.ts`
/// (`node --experimental-strip-types --test …`, CI job "Analyze").
void main() {
  final fn = File('supabase/functions/birthday-sync/index.ts').readAsStringSync();
  final recipients =
      File('supabase/functions/birthday-sync/recipients.ts').readAsStringSync();
  final guard = File('supabase/functions/birthday-sync/guard.ts').readAsStringSync();
  final sql = File('supabase/sql/birthday_sync_guard.sql').readAsStringSync();
  final ci = File('.github/workflows/ci.yml').readAsStringSync();

  group('Multi-Tenant Security: birthday notifications', () {
    test('the recipients come from recipients.ts, not from tenant membership alone', () {
      expect(fn, contains("from './recipients.ts'"));
      expect(fn, contains('birthdayRecipients({'));
      expect(fn, contains('for (const recipient of recipients)'));
      // The old filter (every member of the tenant) is gone.
      expect(fn, isNot(contains('tenantUserIds.includes(nd.id)')));
      expect(fn, isNot(contains('.neq("role", 3)')));
    });

    test('only leads are loaded for the list, members only for their own wish', () {
      expect(fn, contains('const LEAD_ROLES = [1, 5];'));
      expect(fn, contains(".in('role', LEAD_ROLES)"));
      expect(fn, contains(".in('userId', chunk)"));
    });

    test('only Admin and Verantwortliche get the list, others only their own wish', () {
      expect(recipients, contains('BIRTHDAY_LIST_ROLES = [1, 5]'));
      expect(recipients, contains('const NO_WISH_ROLES = [3, 7];'));
      expect(recipients, contains('if (Number(tu.tenantId) !== tenant) continue;'));
      expect(recipients, contains('Number(b.tenantId) === tenant && b.pending !== true'));
      expect(recipients, contains('if (BIRTHDAY_LIST_ROLES.includes(role)) leads.add(userId);'));
      expect(recipients, contains('} else if (leads.has(userId) && birthdays.length > 0) {'));
    });

    test('archived (handed over) members of the tenant are left out', () {
      expect(recipients, contains('export function archivedAccounts('));
      expect(recipients, contains('if (!userId || archived.has(userId)) continue;'));
      expect(fn, contains(".select('tenantId, appId, left')"));
      // Archived rows are loaded per tenant (not per appId), so a stored appId
      // with whitespace cannot hide an archived former lead.
      expect(fn, contains(".not('left', 'is', null)"));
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
      final loop = fn.indexOf('for (const recipient of recipients)');
      final claim = fn.indexOf('.from(SENT_TABLE)', loop);
      expect(claim, greaterThan(loop));
      for (final send in ['sendPushToUser(supabase', 'telegram.sendMessage(', 'logNotification(supabase']) {
        expect(send.allMatches(fn).length, 1, reason: send);
        expect(fn.indexOf(send), greaterThan(claim), reason: send);
      }
      expect(fn, isNot(contains('for (const user of allNotifications')));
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
      expect(check, lessThan(fn.indexOf('await getBirthdays()')));
      expect(guard, contains("if (method.toUpperCase() !== 'POST') return { ok: false, status: 405 };"));
      expect(guard, contains("export const CRON_SECRET_HEADER = 'x-cron-secret';"));
    });

    test('one notification per tenant, recipient and day', () {
      expect(fn, contains("const SENT_TABLE = 'birthday_notifications_sent';"));
      expect(fn, contains("onConflict: 'tenant_id,user_id,day', ignoreDuplicates: true"));
      expect(sql, contains('primary key (tenant_id, user_id, day)'));
      expect(sql, contains('enable row level security'));
      expect(sql, contains("'x-cron-secret'"));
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

    test('the Edge Function tests run in CI', () {
      expect(ci, contains('supabase/functions/birthday-sync/recipients.test.ts'));
      expect(ci, contains('supabase/functions/birthday-sync/guard.test.ts'));
    });
  });
}
