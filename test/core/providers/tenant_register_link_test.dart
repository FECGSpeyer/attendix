// The registration link (tenants.register_id) is read only by admins and
// Verantwortliche: through public.tenant_register_id
// (supabase/sql/register_link_schutz.sql). From Stufe 3
// (register_link_schutz_stufe3.sql) accounts may not read the column
// itself, so the app never asks for it with `select('*')`. From Stufe 2
// (register_link_schutz_stufe2.sql) a sign-up by link only passes with the
// group's valid link.
import 'dart:convert';
import 'dart:io';

import 'package:attendix/core/config/supabase_config.dart';
import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/core/providers/tenant_providers.dart';
import 'package:attendix/core/utils/async_value_utils.dart';
import 'package:attendix/data/models/tenant/tenant.dart';
import 'package:attendix/data/models/tenant/tenant_columns.dart';
import 'package:attendix/data/repositories/base_repository.dart' show RepositoryException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../fixtures/db_columns.dart';
import '../../helpers/source_reader.dart';

const _link = '11111111-1111-4111-8111-111111111111';

http.Response _json(http.Request request, Object? body, {int status = 200}) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'}, request: request);

/// The selected group; tests switch it like the app does.
final _tenantId = StateProvider<int?>((ref) => 7);

ProviderContainer _container(List<http.Request> requests, http.Response Function(http.Request) answer,
    {int? tenantId = 7, Role role = Role.admin, Future<TenantUser?> Function(int? tenantId)? tenantUser}) {
  final client = SupabaseClient(
    'https://api.attendix.de',
    'anon-key',
    httpClient: MockClient((request) async {
      requests.add(request);
      return answer(request);
    }),
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );
  final container = ProviderContainer(overrides: [
    supabaseClientProvider.overrideWithValue(client),
    _tenantId.overrideWith((ref) => tenantId),
    currentTenantIdProvider.overrideWith((ref) => ref.watch(_tenantId)),
    currentRoleProvider.overrideWithValue(role),
    currentAuthUserIdProvider.overrideWithValue('u1'),
    currentTenantUserProvider.overrideWith((ref) {
      final id = ref.watch(_tenantId);
      if (tenantUser != null) return tenantUser(id);
      return Future.value(id == null ? null : TenantUser(tenantId: id, userId: 'u1', role: role.value));
    }),
  ]);
  addTearDown(container.dispose);
  addTearDown(client.dispose);
  return container;
}

/// All Dart files below [dir].
Iterable<File> _dartFiles(String dir) => Directory(dir)
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart') && !f.path.endsWith('.freezed.dart'));

String _sql(String name) => File('supabase/sql/$name').readAsStringSync();

/// [sql] without `--` comments (the rollback blocks in the headers).
String _code(String sql) => sql.split('\n').where((l) => !l.trimLeft().startsWith('--')).join('\n');

void main() {
  group('Multi-Tenant Security: registration link of the current group', () {
    test('comes from tenant_register_id for the current group only', () async {
      final requests = <http.Request>[];
      final container = _container(requests, (r) => _json(r, _link));

      expect(await container.read(currentTenantRegisterIdProvider.future), _link);
      expect(requests.single.url.path, '/rest/v1/rpc/tenant_register_id');
      expect(jsonDecode(requests.single.body), {'p_tenant_id': 7});
    });

    test('a group switch asks for the new group and shows nothing of the old one meanwhile', () async {
      final requests = <http.Request>[];
      final container = _container(requests, (r) {
        final id = (jsonDecode(r.body) as Map)['p_tenant_id'];
        return _json(r, id == 7 ? _link : null);
      });
      final sub = container.listen(currentTenantRegisterIdProvider, (_, __) {});
      addTearDown(sub.close);
      expect(await container.read(currentTenantRegisterIdProvider.future), _link);

      container.read(_tenantId.notifier).state = 8;
      final switching = container.read(currentTenantRegisterIdProvider);
      expect(rdLoadedValue<String?>(switching), isNull);
      expect(rdHasLoadedValue(switching), isFalse);

      expect(await container.read(currentTenantRegisterIdProvider.future), isNull);
      expect(jsonDecode(requests.last.body), {'p_tenant_id': 8});
      expect(rdHasLoadedValue(container.read(currentTenantRegisterIdProvider)), isTrue);
    });

    test('waits for the role in the current group: asks nothing with the previous group\'s row', () async {
      final requests = <http.Request>[];
      // The account's row still belongs to group 7 while group 8 is selected.
      final container = _container(requests, (r) => _json(r, _link),
          tenantId: 8, tenantUser: (_) async => const TenantUser(tenantId: 7, userId: 'u1', role: 1));

      expect(await container.read(currentTenantRegisterIdProvider.future), isNull);
      expect(requests, isEmpty);
    });

    test('the loaded row itself must be an admin / Verantwortliche row of this account', () async {
      // Role watched as admin, but the loaded row is a member's (role changed
      // meanwhile) or belongs to another account (account switch).
      for (final row in [
        const TenantUser(tenantId: 7, userId: 'u1', role: 3),
        const TenantUser(tenantId: 7, userId: 'someone-else', role: 1),
      ]) {
        final requests = <http.Request>[];
        final container = _container(requests, (r) => _json(r, _link), tenantUser: (_) async => row);

        expect(await container.read(currentTenantRegisterIdProvider.future), isNull, reason: '$row');
        expect(requests, isEmpty, reason: '$row');
      }
    });

    test('null (off, or not admin / Verantwortliche) means no link', () async {
      final requests = <http.Request>[];
      final container = _container(requests, (r) => _json(r, null));

      expect(await container.read(currentTenantRegisterIdProvider.future), isNull);
    });

    test('other roles ask nothing: the database would not hand it out anyway', () async {
      for (final role in Role.values.where((r) => r != Role.admin && r != Role.responsible)) {
        final requests = <http.Request>[];
        final container = _container(requests, (r) => _json(r, _link), role: role);

        expect(await container.read(currentTenantRegisterIdProvider.future), isNull, reason: role.name);
        expect(requests, isEmpty, reason: role.name);
      }
      final requests = <http.Request>[];
      final container = _container(requests, (r) => _json(r, _link), role: Role.responsible);
      expect(await container.read(currentTenantRegisterIdProvider.future), _link);
    });

    test('without a group nothing is asked', () async {
      final requests = <http.Request>[];
      final container = _container(requests, (r) => _json(r, _link), tenantId: null);

      expect(await container.read(currentTenantRegisterIdProvider.future), isNull);
      expect(requests, isEmpty);
    });

    test('before Stufe 1: the column of the current group directly', () async {
      final requests = <http.Request>[];
      final container = _container(requests, (r) {
        if (r.url.path.contains('/rpc/')) {
          return _json(r, {'code': 'PGRST202', 'message': 'Could not find the function', 'details': null, 'hint': null},
              status: 404);
        }
        return _json(r, {'register_id': _link});
      });

      expect(await container.read(currentTenantRegisterIdProvider.future), _link);
      final direct = requests.last.url;
      expect(direct.path, '/rest/v1/tenants');
      expect(direct.queryParameters['select'], 'register_id');
      expect(direct.queryParameters['id'], 'eq.7');
    });

    test('any other error is shown, not replaced by the direct query', () async {
      final requests = <http.Request>[];
      final container = _container(
        requests,
        (r) => _json(r, {'code': '42501', 'message': 'permission denied', 'details': null, 'hint': null}, status: 403),
      );

      await expectLater(container.read(currentTenantRegisterIdProvider.future), throwsA(isA<RepositoryException>()));
      expect(requests, hasLength(1));
    });
  });

  group('Multi-Tenant Security: tenants are read without register_id', () {
    final columns = tenantColumns.split(',').map((c) => c.trim()).toList();

    test('the column list leaves register_id out and exists in the database', () {
      expect(columns, isNot(contains('register_id')));
      expect(columns.toSet(), hasLength(columns.length));
      expect(kDbColumns['tenants']!.containsAll(columns), isTrue,
          reason: 'unknown: ${columns.where((c) => !kDbColumns['tenants']!.contains(c))}');
    });

    test('every database field of the model is in the list', () {
      // role, favorite come from tenantUsers; perc/percColor are no columns.
      const notColumns = {'role', 'favorite', 'perc', 'percColor', 'register_id'};
      final keys = const Tenant(shortName: '', longName: '').toJson().keys.where((k) => !notColumns.contains(k));
      expect(columns.toSet().containsAll(keys), isTrue,
          reason: 'missing: ${keys.where((k) => !columns.contains(k))}');
    });

    final star = RegExp(
        r"""\.from\(\s*(?:'tenants'|"tenants"|\w+\.tenants\w*)\s*\)(?:(?!;).)*?\.select\(\s*(?:['"]\s*\*|\))""",
        dotAll: true);
    // Embedded reads of tenants, with or without an alias:
    // tenant:tenant_id(*), tenant_id(*), tenantId(*), tenants(*), tenants!fk(*).
    final embedded = RegExp(r"\b(?:\w+\s*:\s*)?(?:tenants?|tenant_id|tenantId)(?:!\w+)?\s*\(\s*\*");

    test('the scanner below finds all-column reads', () {
      expect(star.hasMatch("supabase\n  .from('tenants')\n  .select('*')\n  .eq('id', 1);"), isTrue);
      expect(star.hasMatch(".from('tenants').insert(row).select().single();"), isTrue);
      expect(star.hasMatch(".from('tenants').select(tenantColumns);"), isFalse);
      expect(star.hasMatch(".from(TableNames.tenants).select(\"*, x\");"), isTrue);
      expect(star.hasMatch(".from('tenants').select('*, tenantUsers(role)');"), isTrue);
      expect(embedded.hasMatch(".select('tenant:tenant_id(*)')"), isTrue);
      expect(embedded.hasMatch(".select('tenant:tenant_id(\$tenantColumns)')"), isFalse);
      expect(embedded.hasMatch(".select('*, tenantId(*)')"), isTrue);
      expect(embedded.hasMatch(".select('id, tenant_id ( * )')"), isTrue);
      expect(embedded.hasMatch(".select('*, tenants!inner(*)')"), isTrue);
      expect(embedded.hasMatch(".select('*, parent_tenant(*)')"), isFalse);
      expect(embedded.hasMatch(".eq('tenantId', id)"), isFalse);
    });

    test('no query reads all columns of tenants', () {
      final findings = <String>[];
      for (final file in _dartFiles('lib')) {
        final source = file.readAsStringSync();
        for (final m in star.allMatches(source)) {
          findings.add('${file.path}: ${m.group(0)!.replaceAll(RegExp(r'\s+'), ' ')}');
        }
        for (final m in embedded.allMatches(source)) {
          findings.add('${file.path}: ${m.group(0)}');
        }
      }
      expect(findings, isEmpty);
    });

    test('the screens take the link from the database, not from the group row', () {
      final readers = <String>[];
      for (final file in _dartFiles('lib')) {
        // The visitor's own link (the one they opened).
        if (file.path.startsWith('lib/features/registration/')) continue;
        if (RegExp(r'\.registerId\b').hasMatch(file.readAsStringSync())) readers.add(file.path);
      }
      expect(readers, isEmpty);
      for (final path in [
        'lib/features/people/presentation/widgets/members/invite_sheet.dart',
        'lib/features/settings/presentation/pages/general_settings_page.dart',
        'lib/features/settings/presentation/pages/manage_page.dart',
      ]) {
        expect(readDartLibrary(path), contains('currentTenantRegisterIdProvider'), reason: path);
      }
    });
  });

  group('Multi-Tenant Security: SQL of the registration link', () {
    final stage1 = _code(_sql('register_link_schutz.sql'));
    final stage2 = _code(_sql('register_link_schutz_stufe2.sql'));

    test('Stufe 1: the link only for admins and Verantwortliche of that group', () {
      final fn = RegExp(r'create or replace function public\.tenant_register_id\(p_tenant_id bigint\)(.*?)\$\$;',
              dotAll: true)
          .firstMatch(stage1)!
          .group(0)!;
      expect(fn, contains('security definer'));
      expect(fn, contains("set search_path = ''"));
      expect(fn, contains('tu."tenantId" = t.id'));
      expect(fn, contains('tu."userId" = (select auth.uid())::text'));
      expect(fn, contains('tu.role in (1, 5)'));
      expect(fn, contains('t.id = p_tenant_id'));
      // A person of that account who left or is pending gets nothing; an
      // account without a person in the group still does.
      expect(fn, contains('p."appId" = (select auth.uid())'));
      expect(fn, contains('p."left" is null'));
      expect(fn, contains('p.pending is not true'));
      expect(stage1, contains('revoke all on function public.tenant_register_id(bigint) from public, anon, authenticated;'));
      expect(stage1, contains('grant execute on function public.tenant_register_id(bigint) to authenticated;'));
      expect(stage1, isNot(contains('tenant_register_id(bigint) to anon')));
    });

    test('Stufe 1: the link check compares the request header with the link of the group', () {
      final fn = RegExp(r'create or replace function private\.registration_link_tenant\(p_tenant_id bigint\)(.*?)\$\$;',
              dotAll: true)
          .firstMatch(stage1)!
          .group(0)!;
      expect(fn, contains('security definer'));
      expect(fn, contains("set search_path = ''"));
      expect(fn, contains("current_setting('request.headers', true)"));
      expect(fn, contains("->> 'x-register-id'"));
      expect(fn, contains('t.id = p_tenant_id'));
      expect(fn, contains('t.register_id is not null'));
      // Trimmed, lower case, an empty header is no link.
      expect(fn, contains("lower(t.register_id::text) = nullif(lower(btrim("));
      expect(fn, contains("->> 'x-register-id')), '')"));
      // All or nothing.
      expect(stage1.indexOf('begin;'), lessThan(stage1.indexOf('create or replace function')));
      expect(stage1.lastIndexOf('commit;'), greaterThan(stage1.lastIndexOf(r'$$;')));
      // Stufe 1 changes no policy and no table right.
      expect(stage1, isNot(contains('alter policy')));
      expect(stage1, isNot(contains('on public.tenants')));
    });

    test('Stufe 2: one transaction, every registration policy asks for the link', () {
      expect(stage2.indexOf('begin;'), lessThan(stage2.indexOf('alter policy')));
      expect(stage2.lastIndexOf('commit;'), greaterThan(stage2.indexOf('Stufe 2 abgebrochen')));
      expect(stage2, contains("p.tablename in ('player', 'tenantUsers')"));
      expect(stage2, contains("new_fn constant text := 'private.registration_link_tenant(\"tenantId\")';"));
      // qual too: reading and changing the fresh registration without sign-in.
      expect(stage2, contains("new_qual := regexp_replace(r.qual, any_pattern, new_fn, 'g');"));
      expect(stage2, contains('Stufe 2 abgebrochen, diese Policies prüfen noch nicht den Link'));
      expect(stage2, contains('Stufe 2 abgebrochen, keine Registrierungs-Policy mit Link-Prüfung'));
      expect(stage2, contains("to_regprocedure('private.registration_link_tenant(bigint)') is null"));
      expect(stage2, isNot(contains('on public.tenants')));
      // Permissive policies are ORed: none may read register_id itself, and
      // every one for anon checks the link.
      expect(stage2, contains('Stufe 2 abgebrochen, diese Policies lesen tenants.register_id direkt'));
      expect(stage2, contains("~* 'register_id'"));
      expect(stage2, contains('Stufe 2 abgebrochen, diese Policies für anon prüfen den Link nicht'));
      expect(stage2, contains("('anon' = any (p.roles) or 'public' = any (p.roles))"));
      // USING and WITH CHECK are judged each on its own, not concatenated.
      final anonGuard = stage2.substring(stage2.indexOf("('anon' = any (p.roles) or 'public' = any (p.roles))"));
      expect(anonGuard.substring(0, anonGuard.indexOf('if found')),
          allOf(contains('p.qual not like'), contains('or p.with_check not like')));
    });

    test('rollbacks reload the PostgREST schema, Stufe 2 restores by role', () {
      for (final name in ['register_link_schutz.sql', 'register_link_schutz_stufe2.sql', 'register_link_schutz_stufe3.sql']) {
        final header = _sql(name).split('\n').takeWhile((l) => l.startsWith('--') || l.trim().isEmpty).join('\n');
        final rollback = header.substring(header.indexOf('Rückbau'));
        expect(rollback, contains("notify pgrst, 'reload schema';"), reason: name);
      }
      final header2 = _sql('register_link_schutz_stufe2.sql');
      expect(header2, contains("old_fn := case when 'anon' = any (r.roles) or 'public' = any (r.roles) then old_anon else old_auth end;"));
      expect(header2, isNot(contains("replace(r.qual, new_fn, old_anon)")));
    });

    test('Stufe 2 and 3 wait for the native apps and the Ionic app', () {
      final header2 = _sql('register_link_schutz_stufe2.sql');
      expect(header2, isNot(contains('Registrierungslinks öffnen im Web')));
      expect(header2, contains('Mac-, iPhone- und Android-Apps'));
      expect(header2, contains('Ionic-App'));
      final stage3 = _sql('register_link_schutz_stufe3.sql');
      expect(stage3, contains('GESPERRT'));
      expect(_code(stage3), contains("current_setting('attendix.stufe3_freigegeben', true) is distinct from 'ja'"));
      expect(_code(stage3).indexOf('attendix.stufe3_freigegeben'),
          lessThan(_code(stage3).indexOf('revoke select on public.tenants from authenticated')));
      final script3 = File('supabase/sql/register_link_schutz_stufe3.sh').readAsStringSync();
      expect(script3, contains('--freigegeben'));
      expect(script3, contains("set attendix.stufe3_freigegeben = 'ja';"));
    });

    test('the deploy scripts check first and end with == DONE', () {
      for (final stage in ['1', '2', '3']) {
        final script = File('supabase/sql/register_link_schutz_stufe$stage.sh').readAsStringSync();
        expect(script, contains('set -euo pipefail'), reason: stage);
        expect(script, contains('ON_ERROR_STOP=1'), reason: stage);
        expect(script.indexOf('== Vorprüfung'), lessThan(script.indexOf('== Einspielen')), reason: stage);
        expect(script.trimRight(), endsWith('echo "== DONE"'), reason: stage);
      }
      // Stufe 2 --check only tries the file in a transaction that is rolled back.
      expect(File('supabase/sql/register_link_schutz_stufe2.sh').readAsStringSync(),
          allOf(contains("sed 's/^commit;\$/rollback;/'"), contains("grep -cx 'commit;'")));
    });

    test('the deploy scripts reject unknown and extra arguments, --help only shows help', () {
      for (final stage in ['1', '2', '3']) {
        final script = File('supabase/sql/register_link_schutz_stufe$stage.sh').readAsStringSync();
        expect(script, contains(r'"$#"'), reason: stage);
        expect(script, contains('--help'), reason: stage);
        expect(script, contains('exit 2'), reason: stage);
        expect(script.indexOf('--help'), lessThan(script.indexOf('docker compose')), reason: stage);
      }
      expect(File('supabase/sql/register_link_schutz_stufe2.sh').readAsStringSync(), contains('Checkliste vor dem Einspielen'));
    });

    test('Stufe 1 script checks every column the app reads from tenants', () {
      final script = File('supabase/sql/register_link_schutz_stufe1.sh').readAsStringSync();
      final list = RegExp(r"^TENANT_COLUMNS='([^']*)'", multiLine: true).firstMatch(script)!.group(1)!;
      expect(list.split(',').map((c) => c.trim()).toList(),
          tenantColumns.split(',').map((c) => c.trim()).toList());
      expect(script, contains('information_schema.columns'));
      expect(script, contains('fail "in public.tenants fehlen Spalten'));
    });

    test('Stufe 3: register_id unreadable, every other column readable as before', () {
      final stage3 = _code(_sql('register_link_schutz_stufe3.sql'));
      expect(stage3.indexOf('begin;'), lessThan(stage3.indexOf('revoke select on public.tenants from authenticated')));
      expect(stage3.lastIndexOf('commit;'), greaterThan(stage3.indexOf('revoke select on public.tenants from authenticated')));
      expect(stage3, contains("to_regprocedure('public.tenant_register_id(bigint)') is null"));
      expect(stage3, contains("to_regprocedure('public.public_register_tenant(text)') is null"));
      expect(stage3, contains("to_regprocedure('public.public_register_groups(text)') is null"));
      expect(stage3, contains('Stufe 3 abgebrochen, diese Policies lesen register_id'));
      expect(stage3, contains('Stufe 3 abgebrochen, diese Views lesen register_id'));
      expect(stage3, contains("a.attname <> 'register_id'"));
      expect(stage3, contains('grant select (%s) on public.tenants to authenticated'));
      expect(stage3, contains("has_column_privilege('authenticated', 'public.tenants', 'register_id', 'SELECT')"));
      expect(stage3, contains("has_column_privilege('anon', 'public.tenants', 'register_id', 'SELECT')"));
    });

    test('the header name of the app is the one the database reads', () {
      final repo = readDartLibrary('lib/data/repositories/user_registration_repository.dart');
      expect(repo, contains("const registerLinkHeader = 'x-register-id';"));
    });
  });
}
