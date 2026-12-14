import 'package:flutter_test/flutter_test.dart';

import '../../helpers/source_reader.dart';

/// Multi-Tenant Security: the organisation area reads other groups only
/// through SECURITY DEFINER RPCs; the per-group share settings filter by the
/// current tenant on every query.
void main() {
  group('Multi-Tenant Security: organisation area', () {
    final shareSource = readDartLibrary('lib/data/repositories/org_share_repository.dart');
    final areaSource = readDartLibrary('lib/data/repositories/org_area_repository.dart');

    List<String> queries(String source) {
      final starts = RegExp(r"\.from\('").allMatches(source).map((m) => m.start).toList();
      return [
        for (var i = 0; i < starts.length; i++)
          source.substring(starts[i], i + 1 < starts.length ? starts[i + 1] : source.length).split(';').first,
      ];
    }

    test('every share-settings query filters by the current tenant', () {
      final list = queries(shareSource);
      expect(list, isNotEmpty);
      for (final q in list) {
        expect(
          q.contains("'tenantId', currentTenantId") ||
              q.contains("'tenant_id', currentTenantId") ||
              (q.contains("from('tenants')") && q.contains("'id', currentTenantId")),
          isTrue,
          reason: q,
        );
      }
    });

    test('share-settings writes are blocked in the demo', () {
      final writes = RegExp(r'Future<void> (set\w+)\(').allMatches(shareSource).map((m) => m.group(1)!).toList();
      expect(writes, isNotEmpty);
      for (final name in writes) {
        expect(shareSource, contains("ensureNotDemo('$name')"), reason: name);
      }
    });

    test('the organisation area reads tables only through RPCs', () {
      expect(areaSource, isNot(contains(".from('")));
      for (final rpc in [
        'my_admin_orgs',
        'get_org_groups',
        'get_org_events',
        'get_org_members',
        'get_org_admins',
        'org_remove_group',
        'get_org_member_detail',
      ]) {
        expect(areaSource, contains("'$rpc'"), reason: rpc);
      }
    });

    test('the SQL checks the organisation role in every read function', () {
      final sql = readDartLibrary('supabase/sql/org_area.sql') +
          readDartLibrary('supabase/sql/org_area_v2.sql') +
          readDartLibrary('supabase/sql/org_area_v3.sql');
      for (final fn in [
        'get_org_groups',
        'get_org_events',
        'get_org_members',
        'get_org_admins',
        'org_admin_add',
        'org_admin_remove',
        'org_remove_group',
        'get_org_member_detail',
      ]) {
        final start = sql.indexOf('function public.$fn(');
        expect(start, greaterThan(-1), reason: fn);
        final body = sql.substring(start, sql.indexOf(r'$$;', start));
        expect(body, contains('is_org_admin('), reason: fn);
        expect(body.toLowerCase(), contains('security definer'), reason: fn);
      }
    });
  });
}
