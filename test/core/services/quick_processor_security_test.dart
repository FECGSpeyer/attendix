import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Source checks of the Edge Function quick-processor (sign-in/sign-out and
/// pause notifications to the leaders of a group). The behaviour itself is
/// covered by `supabase/functions/quick-processor/handler.test.ts`
/// (`node --experimental-strip-types --test …`, also run by CI).
void main() {
  final index = File('supabase/functions/quick-processor/index.ts').readAsStringSync();
  final handler = File('supabase/functions/quick-processor/handler.ts').readAsStringSync();
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final pause = File('lib/features/self_service/presentation/widgets/self_service_absences.dart')
      .readAsStringSync();

  /// The body of the store method [name] in index.ts.
  String method(String name) {
    final start = index.indexOf('async $name(');
    expect(start, isNot(-1), reason: name);
    final end = index.indexOf('\n  },', start);
    return index.substring(start, end);
  }

  group('Multi-Tenant Security: quick-processor', () {
    test('every request goes through handler.ts', () {
      expect(index, contains('Deno.serve((req) => handleRequest(req, deps));'));
      expect(index, isNot(contains('req.json()')));
    });

    test('the caller is authenticated before anything is read', () {
      final start = handler.indexOf('export async function handleRequest');
      final body = handler.substring(start);
      expect(body.indexOf('identifyCaller(req, deps)'), lessThan(body.indexOf('req.json()')));
      expect(body, contains("if (!caller) return json({ error: 'unauthorized' }, 401);"));
      expect(handler, contains('safeEqual(token, deps.serviceRoleKey)'));
      expect(index, contains('supabase.auth.getUser(token)'));
    });

    test('tenant data is always read with its tenant', () {
      final player = method('player');
      expect(player, contains(".eq('id', id)"));
      expect(player, contains(".eq('tenantId', tenantId)"));
      expect(method('tenantUsers'), contains(".eq('tenantId', tenantId)"));
      expect(method('tenantUsers'), contains(".eq('userId', userId)"));
      expect(method('leadTenantUsers'), contains(".eq('tenantId', tenantId)"));
      expect(method('playersByAppIds'), contains(".eq('tenantId', tenantId)"));
      expect(method('attendanceTypeName'), contains(".eq('tenantId', tenantId)"));
      // person_attendances has no tenantId: attendance and person must match.
      expect(method('personAttendance'), contains('attendance:attendance_id(id, tenantId'));
      expect(method('personAttendance'), contains('person:person_id(id, tenantId, appId, parent_id'));
      expect(handler, contains('if (Number(row.person.tenantId) !== tenant) return null;'));
    });

    test('only the own row, the own child or internal callers', () {
      expect(handler, contains("if (!access) return json({ error: 'forbidden' }, 403);"));
      expect(handler, contains('Number(tu.parent_id) === Number(person.parent_id)'));
      expect(handler, contains("if (!statusMatchesType(type, row.status)) return json({ error: 'status_mismatch' }, 409);"));
      expect(handler, contains("if (player.paused !== true || player.left != null)"));
    });

    test('archived leads get nothing', () {
      expect(handler, contains('return [...leads].filter((id) => hasActive.has(id) || !hasArchived.has(id));'));
      expect(handler, contains('const active = activeLeadIds(tenantId, tenantUsers, players);'));
    });

    test('no raw errors in answers, no personal data in the log', () {
      expect(handler, isNot(contains('error.message')));
      expect(handler, isNot(contains('details:')));
      expect(index, isNot(contains('console.error')));
      expect(RegExp(r'log\(`[^`]*\$\{(name|reason|notes|attId|caller|r\.userId|r\.chatId)').hasMatch(handler), isFalse);
    });

    test('the app reports a pause for the group it was saved in', () {
      final start = pause.indexOf('Future<void> selfServicePause(');
      final body = pause.substring(start, pause.indexOf('Future<void> selfServiceUnpause('));
      expect(body, contains('final tenantId = boundTenantId;'));
      expect(body, contains('notifyPlayerPaused('));
    });

    test('Telegram texts are escaped', () {
      expect(handler, contains('const { messageText } = buildTexts(r.lang, escapeMarkdown);'));
      expect(handler, contains('telegram: pauseTexts(r.lang, escapeMarkdown).messageText,'));
    });

    test('the TypeScript tests run in CI', () {
      expect(ci, contains("node --experimental-strip-types --test 'supabase/functions/**/*.test.ts'"));
    });
  });
}
