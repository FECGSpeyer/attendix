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
  final sql = File('supabase/sql/quick_processor.sql').readAsStringSync();
  final signInOut = File('lib/data/repositories/sign_in_out_repository.dart').readAsStringSync();
  final lifecycle = File('lib/data/repositories/player_repository_lifecycle.dart').readAsStringSync();
  final signInTypes =
      File('lib/data/repositories/cross_tenant_person_attendance.dart').readAsStringSync();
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
      expect(method('linkedPlayers'), contains(".eq('tenantId', tenantId)"));
      expect(method('attendanceTypeName'), contains(".eq('tenantId', tenantId)"));
      expect(method('parent'), contains(".eq('id', id)"));
      expect(method('parent'), contains(".eq('tenantId', tenantId)"));
      expect(method('selfPauseAllowed'), contains(".eq('tenant_id', tenantId)"));
      expect(method('selfPauseAllowed'), contains(".eq('role', 2)"));
      // person_attendances has no tenantId: attendance and person must match.
      expect(method('personAttendance'), contains('attendance:attendance_id(id, tenantId'));
      expect(method('personAttendance'), contains('person:person_id(id, tenantId, appId, parent_id, firstName, lastName, left, pending)'));
      expect(method('personAttendance'), contains('changed_at'));
      expect(method('personAttendance'), contains('archived'));
      expect(method('player'), contains('pending, history'));
      expect(handler, contains('if (positiveInt(row.person.tenantId) !== tenant) return null;'));
    });

    test('only the own row, the own child or internal callers', () {
      expect(handler, contains("if (!access) return json({ error: 'forbidden' }, 403);"));
      expect(handler, contains('positiveInt(tu.parent_id) === parentId'));
      expect(handler, contains("if (!statusMatchesType(type, row.status)) return json({ error: 'status_mismatch' }, 409);"));
      expect(handler, contains("if (player.paused !== true || isSet(player.left))"));
      // membership (not Bewerber / without role) for every user call
      expect(handler, contains('role !== APPLICANT_ROLE && role !== NO_ROLE'));
      expect(handler, contains('if (!isMember(caller.userId, tenant, callerTenantUsers)) return null;'));
      expect(handler, contains('if (!isMember(caller.userId, tenantId, await deps.store.tenantUsers(caller.userId, tenantId)))'));
      // parents: role Elternteil and the own parents row
      expect(handler, contains('Number(tu.role) === PARENT_ROLE'));
      expect(handler, contains('normalizeId(parent.appId) === normalizeId(caller.userId)'));
      // unconfirmed persons, archived Termine, stale or repeated calls
      expect(handler, contains('row.person.pending === true'));
      expect(handler, contains('player.pending === true'));
      expect(handler, contains("if (row.attendance!.archived === true) return json({ error: 'archived' }, 409);"));
      expect(handler, contains("return json({ error: 'stale' }, 409);"));
      expect(handler, contains("return json({ error: 'rate_limited' }, 429);"));
    });

    test('the pause reason comes from the database', () {
      expect(handler, contains('const reason = pause ? pauseReasonOf(pause.text) : \'\';'));
      expect(handler, isNot(contains('body.reason')));
      expect(handler, isNot(contains('body.notes')));
      expect(handler, contains('deps.store.selfPauseAllowed(tenantId)'));
    });

    test('the cooldown function is only for the service role', () {
      expect(index, contains("supabase.rpc('quick_processor_take'"));
      expect(sql, contains('alter table public.quick_processor_sends enable row level security;'));
      expect(sql, contains('revoke all on function public.quick_processor_take(text, text, integer, integer) from public, anon, authenticated;'));
      expect(sql, contains('grant execute on function public.quick_processor_take(text, text, integer, integer) to service_role;'));
    });

    test('Telegram calls have a timeout', () {
      expect(index, contains('signal: AbortSignal.timeout(TELEGRAM_TIMEOUT_MS)'));
    });

    test('archived leads get nothing', () {
      expect(handler, contains('return [...leads].filter((id) => hasActive.has(id) || !hasArchived.has(id));'));
      expect(handler, contains('const active = activeLeadIds(tenantId, leads, players);'));
    });

    test('no raw errors in answers, no personal data in the log', () {
      expect(handler, isNot(contains('error.message')));
      expect(handler, isNot(contains('details:')));
      expect(index, isNot(contains('console.error')));
      expect(RegExp(r'log\(`[^`]*\$\{(name|reason|notes|attId|caller|r\.userId|r\.chatId)').hasMatch(handler), isFalse);
    });

    test('the app writes what the server checks before it calls it', () {
      // changed_at of the row (freshness), written before _notify
      final update = signInOut.substring(signInOut.indexOf('Future<void> _updatePersonAttendances('));
      expect(update.substring(0, update.indexOf('\n  }')), contains("'changed_at': DateTime.now().toUtc().toIso8601String(),"));
      for (final name in ['Future<void> signIn(', 'Future<void> signOut(', 'Future<void> updateAttendanceNote(']) {
        final body = signInOut.substring(signInOut.indexOf(name));
        expect(body.indexOf('_updatePersonAttendances('), lessThan(body.indexOf('_notify(')), reason: name);
      }
      // the pause entry: date now, type paused, text "<Grund> (bis dd.MM.yyyy)"
      final pausePlayer = lifecycle.substring(lifecycle.indexOf('Future<List<Map<String, dynamic>>> pausePlayer('));
      final entry = pausePlayer.substring(0, pausePlayer.indexOf("'type': PlayerHistoryType.paused.value"));
      expect(entry, contains("'date': DateTime.now().toUtc().toIso8601String(),"));
      expect(pause, contains(r"'${input.reason} (bis ${DateFormat('dd.MM.yyyy').format(input.until!)})'"));
      expect(handler, contains(r'\(bis \d{1,2}\.\d{1,2}\.\d{4}\)'));
    });

    test('every sign-in type of the app is one the server knows', () {
      final serverTypes = RegExp(r"export const SIGNIN_TYPES = \[([^\]]*)\];").firstMatch(handler)!.group(1)!;
      final enumBody = signInTypes.substring(signInTypes.indexOf('enum SignInType {'));
      final appTypes = RegExp(r"^  \w+\('(\w+)'\)[,;]", multiLine: true)
          .allMatches(enumBody.substring(0, enumBody.indexOf('const SignInType(')))
          .map((m) => m.group(1)!)
          .toList();
      expect(appTypes, ['signin', 'neutralSignin', 'lateSignin']);
      for (final type in appTypes) {
        expect(serverTypes, contains("'$type'"), reason: type);
      }
      // older app versions still send lateSignIn
      expect(handler, contains("TYPE_ALIASES: Record<string, string> = { lateSignIn: 'lateSignin' };"));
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

    test('the TypeScript tests and the type check run in CI', () {
      expect(ci, contains("node --experimental-strip-types --test 'supabase/functions/**/*.test.ts'"));
      expect(ci, contains('name: Type-check the Edge Functions'));
      expect(ci, contains('deno check "\${files[@]}"'));
    });
  });
}
