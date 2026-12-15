// Registration by link proves the link: every insert of a sign-up
// (tenantUsers, player) carries the link id in the header "x-register-id".
// From Stufe 2 (supabase/sql/register_link_schutz_stufe2.sql) the database
// accepts the sign-up only with the group's valid link, not just the
// group's id.
import 'dart:convert';

import 'package:attendix/core/config/supabase_config.dart';
import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/data/models/tenant/tenant.dart';
import 'package:attendix/data/repositories/user_registration_repository.dart';
import 'package:attendix/features/registration/data/providers/registration_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _link = '11111111-1111-4111-8111-111111111111';
const _newUser = '00000000-0000-4000-8000-000000000555';

http.Response _json(http.Request request, Object? body, {int status = 200}) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'}, request: request);

ProviderContainer _container(List<http.Request> requests, http.Response Function(http.Request) answer) {
  final client = SupabaseClient(
    'https://api.attendix.de',
    'anon-key',
    httpClient: MockClient((request) async {
      requests.add(request);
      return answer(request);
    }),
    authOptions: const AuthClientOptions(autoRefreshToken: false, authFlowType: AuthFlowType.implicit),
  );
  final container = ProviderContainer(overrides: [supabaseClientProvider.overrideWithValue(client)]);
  addTearDown(container.dispose);
  addTearDown(client.dispose);
  return container;
}

/// Answers of a sign-up without session (e-mail confirmation pending):
/// the new account, no existing person, the inserted person.
http.Response _signUpFlow(http.Request r) {
  final path = r.url.path;
  if (path == '/auth/v1/signup') {
    return _json(r, {
      'id': _newUser,
      'aud': 'authenticated',
      'role': 'authenticated',
      'email': 'neu@attendix.test',
      'created_at': '2026-12-15T10:00:00Z',
      'app_metadata': {'provider': 'email'},
      'user_metadata': <String, dynamic>{},
      'identities': [
        {
          'id': _newUser,
          'identity_id': '00000000-0000-4000-8000-000000000556',
          'user_id': _newUser,
          'provider': 'email',
          'identity_data': {'sub': _newUser},
          'created_at': '2026-12-15T10:00:00Z',
          'last_sign_in_at': '2026-12-15T10:00:00Z',
          'updated_at': '2026-12-15T10:00:00Z',
        },
      ],
    });
  }
  if (path == '/rest/v1/player' && r.method == 'GET') return _json(r, null);
  if (path == '/rest/v1/player' && r.method == 'POST') {
    final body = jsonDecode(r.body);
    final row = body is List ? body.first : body;
    return _json(r, {'id': (row as Map)['id']}, status: 201);
  }
  if (path == '/rest/v1/tenantUsers' && r.method == 'POST') return http.Response('', 201, request: r);
  return _json(r, {'code': 'XX000', 'message': 'unexpected ${r.method} $path', 'details': null, 'hint': null},
      status: 500);
}

Tenant _tenant({String? registerId = _link}) => const Tenant(
      id: 7,
      shortName: 'SO',
      longName: 'Stadtorchester',
      registrationFields: [],
    ).copyWith(registerId: registerId);

List<http.Request> _inserts(List<http.Request> requests) =>
    requests.where((r) => r.method == 'POST' && r.url.path.startsWith('/rest/v1/')).toList();

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Multi-Tenant Security: registration proves its link', () {
    test('the group of a link keeps the link it was opened with', () async {
      final requests = <http.Request>[];
      final container = _container(requests, (r) => _json(r, {'id': 7, 'shortName': 'SO', 'longName': 'Stadtorchester'}));

      final tenant = await container.read(tenantByRegisterIdProvider(' $_link ').future);

      expect(tenant?.id, 7);
      expect(tenant?.registerId, _link);
    });

    test('a sign-up without session sends the link with the membership and the person', () async {
      final requests = <http.Request>[];
      final container = _container(requests, _signUpFlow);
      final service = container.read(registrationServiceProvider);

      final result = await service.register(
        tenant: _tenant(),
        formData: RegistrationFormData(
          email: 'neu@attendix.test',
          password: 'geheim-123',
          firstName: 'Nina',
          lastName: 'Neu',
          groupId: 1,
        ),
      );

      expect(result.success, isTrue, reason: result.errorMessage);
      final inserts = _inserts(requests);
      expect(inserts.map((r) => r.url.path), ['/rest/v1/tenantUsers', '/rest/v1/player']);
      for (final insert in inserts) {
        expect(insert.headers[registerLinkHeader], _link, reason: insert.url.path);
      }
      // Without sign-in the check for an existing person needs the link too.
      final lookup = requests.singleWhere((r) => r.method == 'GET' && r.url.path == '/rest/v1/player');
      expect(lookup.headers[registerLinkHeader], _link);
      // The person goes into the group of the link, nowhere else.
      expect((jsonDecode(inserts.last.body) as Map)['tenantId'], 7);
      expect((jsonDecode(inserts.first.body) as Map)['tenantId'], 7);
    });

    test('a parent registering a child sends the link as well', () async {
      final requests = <http.Request>[];
      final container = _container(requests, _signUpFlow);
      final service = container.read(registrationServiceProvider);
      final formData = RegistrationFormData(
        email: 'neu@attendix.test',
        password: 'geheim-123',
        firstName: 'Eva',
        lastName: 'Eltern',
      )..forChildren = true;
      formData.children.first
        ..firstName = 'Kim'
        ..lastName = 'Eltern'
        ..groupId = 1;

      final result = await service.registerChildren(tenant: _tenant(), formData: formData);

      expect(result.success, isTrue, reason: result.errorMessage);
      final inserts = _inserts(requests);
      expect(inserts.map((r) => r.url.path), ['/rest/v1/tenantUsers', '/rest/v1/player']);
      for (final insert in inserts) {
        expect(insert.headers[registerLinkHeader], _link, reason: insert.url.path);
      }
    });

    test('a lead adding an account sends no link (that is not a sign-up)', () async {
      final requests = <http.Request>[];
      final container = _container(requests, _signUpFlow);
      final repo = container.read(userRegistrationRepositoryProvider)..bindTenantId(7);

      await repo.addUserToTenant(_newUser, Role.player, 'neu@attendix.test');

      expect(_inserts(requests).single.headers.containsKey(registerLinkHeader), isFalse);
    });

    test('withRegisterLink trims the id and leaves the request alone without one', () async {
      final requests = <http.Request>[];
      final container = _container(requests, _signUpFlow);
      final supabase = container.read(supabaseClientProvider);

      await supabase.from('tenantUsers').insert({'tenantId': 7}).withRegisterLink('  $_link ');
      await supabase.from('tenantUsers').insert({'tenantId': 7}).withRegisterLink('   ');
      await supabase.from('tenantUsers').insert({'tenantId': 7}).withRegisterLink(null);

      final headers = _inserts(requests).map((r) => r.headers[registerLinkHeader]).toList();
      expect(headers, [_link, null, null]);
    });
  });
}
