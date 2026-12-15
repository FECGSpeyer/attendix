// Registration by link (`/register/<register_id>`): the form reads the
// group and its selectable groups through public_register_tenant and
// public_register_groups (supabase/sql/public_song_sharing.sql). The
// database resolves the group from the link, so a visitor without sign-in
// needs no direct access to tenants or instruments (Stufe 2,
// public_song_sharing_stufe2.sql, takes it away).
import 'dart:convert';
import 'dart:io';

import 'package:attendix/core/config/supabase_config.dart';
import 'package:attendix/features/registration/data/providers/registration_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../helpers/source_reader.dart';

const _linkA = '11111111-1111-4111-8111-111111111111';
const _linkB = '22222222-2222-4222-8222-222222222222';

http.Response _json(http.Request request, Object? body, {int status = 200}) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'}, request: request);

/// A container whose Supabase client answers with [answer] and records
/// every request in [requests].
ProviderContainer _container(List<http.Request> requests, http.Response Function(http.Request) answer) {
  final client = SupabaseClient(
    'https://api.attendix.de',
    'anon-key',
    httpClient: MockClient((request) async {
      requests.add(request);
      return answer(request);
    }),
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );
  final container = ProviderContainer(overrides: [supabaseClientProvider.overrideWithValue(client)]);
  addTearDown(container.dispose);
  addTearDown(client.dispose);
  return container;
}

/// PostgREST's answer when a function is not installed.
http.Response _missingFunction(http.Request request) => _json(request, {
  'code': 'PGRST202',
  'message': 'Could not find the function',
  'details': null,
  'hint': null,
}, status: 404);

void main() {
  group('Multi-Tenant Security: registration by link', () {
    test('the groups come from public_register_groups for the register id of the link', () async {
      final requests = <http.Request>[];
      final container = _container(requests, (r) {
        return _json(r, [
          {'id': 2, 'name': 'Cello'},
          {'id': 1, 'name': 'Violine'},
        ]);
      });

      final groups = await container.read(registrationGroupsProvider((registerId: ' $_linkA ', tenantId: 7)).future);

      expect(groups, [
        {'id': 2, 'name': 'Cello'},
        {'id': 1, 'name': 'Violine'},
      ]);
      expect(requests, hasLength(1));
      expect(requests.single.url.path, '/rest/v1/rpc/public_register_groups');
      // Only the link: the database picks the group, a tenant id from the
      // client is never trusted here.
      expect(jsonDecode(requests.single.body), {'p_register_id': _linkA});
    });

    test('two links never share their groups', () async {
      final requests = <http.Request>[];
      final container = _container(requests, (r) {
        final link = (jsonDecode(r.body) as Map)['p_register_id'];
        return _json(r, [
          {'id': link == _linkA ? 1 : 11, 'name': link == _linkA ? 'Violine' : 'Sopran'},
        ]);
      });

      final a = await container.read(registrationGroupsProvider((registerId: _linkA, tenantId: 1)).future);
      final b = await container.read(registrationGroupsProvider((registerId: _linkB, tenantId: 2)).future);

      expect(a.map((g) => g['name']), ['Violine']);
      expect(b.map((g) => g['name']), ['Sopran']);
      expect(requests.map((r) => (jsonDecode(r.body) as Map)['p_register_id']), [_linkA, _linkB]);
    });

    test('without the function: the same columns of instruments, only of the group of the link', () async {
      final requests = <http.Request>[];
      final container = _container(requests, (r) {
        if (r.url.path.contains('/rpc/')) return _missingFunction(r);
        return _json(r, [
          {'id': 1, 'name': 'Violine', 'maingroup': false},
          {'id': 4, 'name': 'Dirigent', 'maingroup': true},
          {'id': 3, 'name': 'Trompete', 'maingroup': null},
        ]);
      });

      final groups = await container.read(registrationGroupsProvider((registerId: _linkA, tenantId: 7)).future);

      expect(groups.map((g) => g['name']), ['Violine', 'Trompete']);
      expect(requests, hasLength(2));
      final direct = requests.last.url;
      expect(direct.path, '/rest/v1/instruments');
      expect(direct.queryParameters['tenantId'], 'eq.7');
      expect(direct.queryParameters['select'], 'id,name,maingroup');
    });

    test('any other error is shown, not replaced by the direct query', () async {
      final requests = <http.Request>[];
      final container = _container(
        requests,
        (r) => _json(r, {'code': '42501', 'message': 'permission denied', 'details': null, 'hint': null}, status: 403),
      );

      await expectLater(
        container.read(registrationGroupsProvider((registerId: _linkA, tenantId: 7)).future),
        throwsA(isA<PostgrestException>()),
      );
      expect(requests.map((r) => r.url.path), ['/rest/v1/rpc/public_register_groups']);
    });

    test('the group of a link comes from public_register_tenant, a malformed link asks nothing', () async {
      final requests = <http.Request>[];
      final container = _container(requests, (r) {
        return _json(r, {'id': 7, 'shortName': 'SO', 'longName': 'Stadtorchester', 'type': 'orchestra'});
      });

      expect(await container.read(tenantByRegisterIdProvider('kein-link').future), isNull);
      expect(requests, isEmpty);

      final tenant = await container.read(tenantByRegisterIdProvider(_linkA).future);
      expect(tenant?.id, 7);
      expect(requests.single.url.path, '/rest/v1/rpc/public_register_tenant');
      expect(jsonDecode(requests.single.body), {'p_register_id': _linkA});
    });

    test('main groups and malformed rows are not selectable', () {
      expect(
        registrationGroupsFromRows([
          {'id': 1, 'name': 'Violine'},
          {'id': 4, 'name': 'Dirigent', 'maingroup': true},
          {'id': '5', 'name': 'Text-ID'},
          {'id': 6},
          'kein Eintrag',
        ]),
        [
          {'id': 1, 'name': 'Violine'},
        ],
      );
      expect(registrationGroupsFromRows(null), isEmpty);
      expect(registrationGroupsFromRows({'id': 1}), isEmpty);
    });

    test('the form asks with the register id of its link', () {
      final form =
          File('lib/features/registration/presentation/pages/tenant_registration_form.dart').readAsStringSync();
      expect(form, contains('registrationGroupsProvider((registerId: widget.registerId, tenantId: tenant.id!))'));
    });

    test('the auto-approve backfill takes the field defaults from the link, not from tenants', () {
      // After Stufe 2 a visitor may not read tenants.additional_fields; the
      // registration has them from public_register_tenant.
      final registration = readDartLibrary('lib/features/registration/data/providers/registration_providers.dart');
      expect(registration, contains('extraFieldDefaults: {'));
      expect(registration, contains('tenant.additionalFields ?? const <ExtraField>[]'));
      final sync = readDartLibrary('lib/data/repositories/player_repository.dart');
      expect(sync, contains('extraFieldDefaults ?? await _loadExtraFieldDefaults(tenantId: tenant)'));
    });

    group('SQL', () {
      final sql = File('supabase/sql/public_song_sharing.sql').readAsStringSync();
      final stage2 = File('supabase/sql/public_song_sharing_stufe2.sql').readAsStringSync();

      String function(String name) {
        final start = sql.indexOf('create or replace function public.$name(');
        expect(start, isNot(-1), reason: name);
        final end = sql.indexOf(r'$$;', start);
        return sql.substring(start, end);
      }

      test('public_register_groups: security definer, fixed search_path, only the group of the link', () {
        final body = function('public_register_groups');
        expect(body, contains('security definer'));
        expect(body, contains('set search_path = public, pg_temp'));
        expect(body, contains('stable'));
        expect(body, contains(r'i."tenantId" = public.public_register_tenant_id(p_register_id)'));
        expect(body, contains('i.maingroup is not true'));
        expect(body, contains("jsonb_build_object('id', i.id, 'name', i.name)"));
        expect(sql, contains('grant execute on function public.public_register_groups(text) to anon, authenticated;'));
      });

      test('an empty link or sharing id matches no group', () {
        for (final name in ['public_register_tenant_id', 'public_song_share_tenant_id']) {
          final body = function(name);
          expect(body, contains("btrim(coalesce(p_"), reason: name);
          expect(body, contains("<> ''"), reason: name);
          expect(body, contains('security definer'), reason: name);
          // Only for the functions of the file, not callable by visitors.
          expect(sql, contains('revoke all on function public.$name(text) from public, anon, authenticated;'));
          expect(sql, isNot(contains('grant execute on function public.$name(')));
        }
        expect(function('public_register_tenant'), contains('public.public_register_tenant_id(p_register_id)'));
      });

      test('Stufe 2 keeps registration working: Ionic policies on the helper, guard, one transaction', () {
        expect(stage2, contains('private.registration_tenant("\\1")'));
        expect(stage2, contains("tenants\\.register_id IS NOT NULL"));
        expect(stage2, contains('Stufe 2 abgebrochen'));
        for (final table in ['player', 'tenantUsers', 'instruments', 'tenants']) {
          expect(stage2, contains("'$table'"), reason: 'guard checks $table');
        }
        final begin = stage2.indexOf('\nbegin;');
        final revoke = stage2.indexOf('revoke all on public.tenants from anon;');
        expect(begin, isNot(-1));
        expect(begin, lessThan(revoke));
        expect(stage2.trimRight(), endsWith('commit;'));
      });
    });
  });
}
