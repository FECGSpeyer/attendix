import 'package:attendix/features/today/data/providers/today_providers.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../factories/test_factories.dart';
import '../../helpers/source_reader.dart';

void main() {
  group('Mehr: own attendance in the other groups', () {
    test('OwnGroupRate rounds like the person page and has no rate without counted Termine', () {
      final tenant = TestFactories.createTenant(id: 3);
      expect(OwnGroupRate(tenant: tenant, attended: 9, counted: 14).percent, 64);
      expect(OwnGroupRate(tenant: tenant, attended: 2, counted: 3).percent, 67);
      expect(OwnGroupRate(tenant: tenant, attended: 0, counted: 0).percent, isNull);
    });

    test('each group is read with a repository bound to that group', () {
      final source = readDartLibrary('lib/features/today/data/providers/today_providers.dart');
      final body = source.substring(source.indexOf('final rdOwnOtherGroupRatesProvider'));
      expect(body, contains('t.id != currentId'));
      expect(body, contains('playerRepositoryForTenantProvider(tenant.id)'));
      expect(body, contains('repo.getPlayerByAppId(userId)'));
      // The group's own season start, settings and role (archived Termine).
      expect(body, contains('personAttendanceWindowStart(seasonStart: tenant.seasonStart)'));
      expect(body, contains('shiftExcusedAsPresent: tenant.shiftExcusedAsPresent'));
      expect(body, contains('viewerRole: Role.fromValue(tenant.role ?? 99)'));
      expect(body, isNot(contains('playerRepositoryWithTenantProvider')));
    });

    test('stats rows stay tenant-bound and honour the role of that group', () {
      final repo = readDartLibrary('lib/data/repositories/player_repository.dart');
      final body = repo.substring(repo.indexOf('getPersonAttendanceStatsRows(int personId'));
      final query = body.substring(0, body.indexOf('catch (e'));
      expect(query, contains(".eq('attendance.tenantId', currentTenantId)"));
      expect(query, contains('canSeeArchivedAttendances(viewerRole ?? currentUserRole)'));
    });

    test('the other groups are folded by default and only shown with more than one group', () {
      final page = readDartLibrary('lib/features/profile/presentation/pages/me_page.dart');
      expect(page, contains('bool _open = false;'));
      expect(page, contains('if (hasOtherGroups) const _OtherGroupsAttendance()'));
      // Loaded only once opened.
      final state = page.substring(page.indexOf('class _OtherGroupsAttendanceState'));
      expect(state.indexOf('if (!_open)'), lessThan(state.indexOf('ref.watch(rdOwnOtherGroupRatesProvider)')));
    });
  });
}
