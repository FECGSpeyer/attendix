import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Source checks of the Edge Function birthday-sync: the birthday list of a
/// tenant only goes to Admins/Verantwortliche of exactly that tenant. The behaviour
/// itself is covered by `supabase/functions/birthday-sync/recipients.test.ts`
/// (`node --experimental-strip-types --test …`).
void main() {
  final fn = File('supabase/functions/birthday-sync/index.ts').readAsStringSync();
  final recipients =
      File('supabase/functions/birthday-sync/recipients.ts').readAsStringSync();

  group('Multi-Tenant Security: birthday notifications', () {
    test('the recipients come from recipients.ts, not from tenant membership alone', () {
      expect(fn, contains("from './recipients.ts'"));
      expect(fn, contains('birthdayRecipients(tenantId, tenantUsers, tenantBirthdays, allNotifications)'));
      expect(fn, contains('for (const recipient of recipients)'));
      // The old filter (every member of the tenant) is gone.
      expect(fn, isNot(contains('tenantUserIds.includes(nd.id)')));
    });

    test('only Admin and Verantwortliche get the list, others only their own wish', () {
      expect(recipients, contains('BIRTHDAY_LIST_ROLES = [1, 5]'));
      expect(recipients, contains('if (Number(tu.tenantId) !== tenant) continue;'));
      expect(recipients, contains('if (Number(b.tenantId) !== tenant || !b.appId) continue;'));
      expect(recipients, contains('if (BIRTHDAY_LIST_ROLES.includes(role)) leads.add(userId);'));
      expect(recipients, contains("} else if (leads.has(userId)) {"));
    });

    test('list or own wish is decided by recipients.ts, not again in index.ts', () {
      expect(fn, contains("recipient.kind === 'self' ? recipient.entry : null"));
      expect(fn, isNot(contains('tenantBirthdays.find(')));
    });

    test('only the recipients of recipients.ts are sent to', () {
      // One send path each, inside the loop over the recipients.
      final loop = fn.indexOf('for (const recipient of recipients)');
      for (final send in ['sendPushToUser(supabase', 'telegram.sendMessage(', 'logNotification(supabase']) {
        expect(send.allMatches(fn).length, 1, reason: send);
        expect(fn.indexOf(send), greaterThan(loop), reason: send);
      }
      expect(fn, isNot(contains('for (const user of allNotifications')));
    });

    test('the queries stay scoped to the tenants with birthdays today', () {
      expect(fn, contains('.in("tenantId", tenantIds)'));
      expect(fn, contains('todaysBirthdays.filter(b => b.tenantId === tenantId)'));
    });
  });
}
