import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/org_area/org_area.dart';
import 'base_repository.dart';

final orgAreaRepositoryProvider = Provider<OrgAreaRepository>((ref) {
  return OrgAreaRepository(ref);
});

/// Bereich „Organisation“ (supabase/sql/org_area.sql).
///
/// Scoping: organisations span several instances, so nothing here filters by
/// the current tenant. Every read goes through a SECURITY DEFINER RPC that
/// takes the organisation id and checks `is_org_admin(org)` for the signed-in
/// account (table `org_admins`). The RPCs return Termine, Ablaufpläne and
/// members of groups that share with the organisation only, never
/// attendance answers, notes or contact data. The only table read is
/// `tenant_groups` (organisation name and branding, readable by all).
class OrgAreaRepository extends BaseRepository {
  OrgAreaRepository(super.ref);

  /// Organisations the signed-in account leads.
  Future<List<OrgAreaOrg>> getMyOrgs() async {
    try {
      final data = await supabase.rpc('my_admin_orgs');
      if (data is! List) return const [];
      return [
        for (final row in data.whereType<Map>())
          if (OrgAreaOrg.fromJson(Map<String, dynamic>.from(row)) case final org?) org,
      ];
    } catch (e, stack) {
      handleError(e, stack, 'getMyOrgs');
      rethrow;
    }
  }

  /// Groups of [orgId] in a stable order (colour per group).
  Future<List<OrgAreaGroup>> getGroups(int orgId) async {
    try {
      final data = await supabase.rpc('get_org_groups', params: {'p_org_id': orgId});
      return OrgAreaGroup.listFromJson(data);
    } catch (e, stack) {
      handleError(e, stack, 'getGroups');
      rethrow;
    }
  }

  /// Termine of all sharing groups of [orgId] between [from] and [to].
  Future<List<OrgAreaEvent>> getEvents(int orgId, DateTime from, DateTime to) async {
    try {
      final data = await supabase.rpc('get_org_events', params: {
        'p_org_id': orgId,
        'p_from': from.toUtc().toIso8601String(),
        'p_to': to.toUtc().toIso8601String(),
      });
      return OrgAreaEvent.listFromJson(data);
    } catch (e, stack) {
      handleError(e, stack, 'getEvents');
      rethrow;
    }
  }

  /// Members of all sharing groups of [orgId].
  Future<List<OrgAreaMember>> getMembers(int orgId) async {
    try {
      final data = await supabase.rpc('get_org_members', params: {'p_org_id': orgId});
      return OrgAreaMember.listFromJson(data);
    } catch (e, stack) {
      handleError(e, stack, 'getMembers');
      rethrow;
    }
  }

  /// Organisation leads of [orgId].
  Future<List<OrgAreaAdmin>> getAdmins(int orgId) async {
    try {
      final data = await supabase.rpc('get_org_admins', params: {'p_org_id': orgId});
      return OrgAreaAdmin.listFromJson(data);
    } catch (e, stack) {
      handleError(e, stack, 'getAdmins');
      rethrow;
    }
  }

  /// Adds the account with [email]. False when no account has this e-mail.
  Future<bool> addAdmin(int orgId, String email) async {
    ensureNotDemo('addOrgAdmin');
    try {
      final data = await supabase.rpc('org_admin_add', params: {'p_org_id': orgId, 'p_email': email.trim()});
      return data == true;
    } catch (e, stack) {
      handleError(e, stack, 'addAdmin');
      rethrow;
    }
  }

  /// Removes [userId]. False when it is the last organisation lead.
  Future<bool> removeAdmin(int orgId, String userId) async {
    ensureNotDemo('removeOrgAdmin');
    try {
      final data = await supabase.rpc('org_admin_remove', params: {'p_org_id': orgId, 'p_user_id': userId});
      return data == true;
    } catch (e, stack) {
      handleError(e, stack, 'removeAdmin');
      rethrow;
    }
  }

  /// Attendance details of the memberships [playerIds] (at most 20).
  Future<List<OrgAreaMemberDetail>> getMemberDetail(int orgId, List<int> playerIds) async {
    try {
      final data = await supabase.rpc(
        'get_org_member_detail',
        params: {'p_org_id': orgId, 'p_player_ids': playerIds.take(20).toList()},
      );
      return OrgAreaMemberDetail.listFromJson(data);
    } catch (e, stack) {
      handleError(e, stack, 'getMemberDetail');
      rethrow;
    }
  }

  /// Removes the group [tenantId] from the organisation (the group itself
  /// stays). False when it did not belong to the organisation.
  Future<bool> removeGroup(int orgId, int tenantId) async {
    ensureNotDemo('removeOrgGroup');
    try {
      final data = await supabase.rpc('org_remove_group', params: {'p_org_id': orgId, 'p_tenant_id': tenantId});
      return data == true;
    } catch (e, stack) {
      handleError(e, stack, 'removeGroup');
      rethrow;
    }
  }
}
