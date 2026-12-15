// The registration link (tenants.register_id) is read only by admins and
// Verantwortliche: through public.tenant_register_id
// (supabase/sql/register_link_schutz.sql). From Stufe 2
// (register_link_schutz_stufe2.sql) accounts may not read the column
// itself, so the app never asks for it with `select('*')`, and a sign-up
// by link only passes with the group's valid link.
import 'dart:convert';
import 'dart:io';

import 'package:attendix/core/config/supabase_config.dart';
import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/core/providers/tenant_providers.dart';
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

ProviderContainer _container(List<http.Request> requests, http.Response Function(http.Request) answer,
    {int? tenantId = 7, Role role = Role.admin}) {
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
    currentTenantIdProvider.overrideWithValue(tenantId),
    currentRoleProvider.overrideWithValue(role),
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
    final embedded = RegExp(r"tenants?:\s*\w+\(\s*\*\s*\)|tenants\(\s*\*\s*\)");

    test('the scanner below finds all-column reads', () {
      expect(star.hasMatch("supabase\n  .from('tenants')\n  .select('*')\n  .eq('id', 1);"), isTrue);
      expect(star.hasMatch(".from('tenants').insert(row).select().single();"), isTrue);
      expect(star.hasMatch(".from('tenants').select(tenantColumns);"), isFalse);
      expect(star.hasMatch(".from(TableNames.tenants).select(\"*, x\");"), isTrue);
      expect(star.hasMatch(".from('tenants').select('*, tenantUsers(role)');"), isTrue);
      expect(embedded.hasMatch(".select('tenant:tenant_id(*)')"), isTrue);
      expect(embedded.hasMatch(".select('tenant:tenant_id(\$tenantColumns)')"), isFalse);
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
      expect(fn, contains('t.register_id::text = lower(btrim('));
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
    });

    test('Stufe 3: register_id unreadable, every other column readable as before', () {
      final stage3 = _code(_sql('register_link_schutz_stufe3.sql'));
      expect(stage3.indexOf('begin;'), lessThan(stage3.indexOf('revoke select on public.tenants from authenticated')));
      expect(stage3.lastIndexOf('commit;'), greaterThan(stage3.indexOf('revoke select on public.tenants from authenticated')));
      expect(stage3, contains("to_regprocedure('public.tenant_register_id(bigint)') is null"));
      expect(stage3, contains("to_regprocedure('public.public_register_tenant(text)') is null"));
      expect(stage3, contains("to_regprocedure('public.public_register_groups(text)') is null"));
      expect(stage3, contains('Stufe 3 abgebrochen, diese Policies lesen register_id'));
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
