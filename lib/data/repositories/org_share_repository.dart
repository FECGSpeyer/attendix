import 'base_repository.dart';

/// One Termin-Art with its organisation visibility.
typedef OrgShareType = ({String id, String name, bool hideInOrg});

/// What the current group shows in the organisation overview.
typedef OrgShareSettings = ({bool shareWithOrg, List<OrgShareType> types});

/// Freigaben of the current group for the Bereich „Organisation“
/// (supabase/sql/org_area.sql): `tenants.share_with_org`,
/// `attendance_types.hide_in_org` and `attendance.show_in_org`.
///
/// Every query filters by the bound tenant (`id` on tenants, `tenant_id` on
/// attendance_types, `tenantId` on attendance).
class OrgShareRepository extends BaseRepository with TenantAwareRepository {
  OrgShareRepository(super.ref);

  Future<OrgShareSettings> getSettings() async {
    try {
      final tenant = await supabase
          .from('tenants')
          .select('share_with_org')
          .eq('id', currentTenantId)
          .maybeSingle();
      final types = await supabase
          .from('attendance_types')
          .select('id, name, hide_in_org, index')
          .eq('tenant_id', currentTenantId)
          .order('index', ascending: true);
      return (
        shareWithOrg: tenant?['share_with_org'] != false,
        types: [
          for (final row in (types as List).whereType<Map>())
            (
              id: '${row['id']}',
              name: '${row['name'] ?? ''}',
              hideInOrg: row['hide_in_org'] == true,
            ),
        ],
      );
    } catch (e, stack) {
      handleError(e, stack, 'getSettings');
      rethrow;
    }
  }

  Future<void> setShareWithOrg(bool value) async {
    ensureNotDemo('setShareWithOrg');
    try {
      await supabase
          .from('tenants')
          .update({'share_with_org': value})
          .eq('id', currentTenantId);
    } catch (e, stack) {
      handleError(e, stack, 'setShareWithOrg');
      rethrow;
    }
  }

  Future<void> setTypeHidden(String typeId, bool hidden) async {
    ensureNotDemo('setTypeHidden');
    try {
      await supabase
          .from('attendance_types')
          .update({'hide_in_org': hidden})
          .eq('id', typeId)
          .eq('tenant_id', currentTenantId);
    } catch (e, stack) {
      handleError(e, stack, 'setTypeHidden');
      rethrow;
    }
  }

  /// The Termin's own setting (null = follows its Termin-Art) and whether
  /// its Termin-Art is hidden.
  Future<({bool? showInOrg, bool typeHidden})> getEventSetting(int attendanceId) async {
    try {
      final row = await supabase
          .from('attendance')
          .select('show_in_org, type:type_id(hide_in_org)')
          .eq('id', attendanceId)
          .eq('tenantId', currentTenantId)
          .maybeSingle();
      final type = row?['type'];
      return (
        showInOrg: row?['show_in_org'] as bool?,
        typeHidden: type is Map && type['hide_in_org'] == true,
      );
    } catch (e, stack) {
      handleError(e, stack, 'getEventSetting');
      rethrow;
    }
  }

  Future<void> setEventShowInOrg(int attendanceId, bool? value) async {
    ensureNotDemo('setEventShowInOrg');
    try {
      await supabase
          .from('attendance')
          .update({'show_in_org': value})
          .eq('id', attendanceId)
          .eq('tenantId', currentTenantId);
    } catch (e, stack) {
      handleError(e, stack, 'setEventShowInOrg');
      rethrow;
    }
  }
}
