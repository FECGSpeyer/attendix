import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/cross_tenant_service.dart' show CrossTenantService;
import 'base_repository.dart';

/// Provider for PracticeRepository (cross-tenant by design: it only reads
/// the signed-in user's own memberships).
final practiceRepositoryProvider = Provider<PracticeRepository>((ref) {
  return PracticeRepository(ref);
});

/// The user's own group (Instrument/Stimme) in one of their tenants.
class OwnPracticeGroup {
  const OwnPracticeGroup({
    required this.tenantId,
    required this.tenantType,
    this.groupName,
    this.groupSynonyms,
    this.isLeaderGroup = false,
  });

  final int tenantId;

  /// `orchestra`, `choir` or `general`.
  final String tenantType;
  final String? groupName;
  final String? groupSynonyms;

  /// Dirigent / Leitung group (`maingroup`), never an instrument.
  final bool isLeaderGroup;
}

/// Reads what the practice tools (Metronom, Stimmgerät) need to decide
/// whether a person plays an instrument in any of their groups.
class PracticeRepository extends BaseRepository {
  PracticeRepository(super.ref);

  /// The own person's group in every tenant the user is a member of.
  /// Tenants without an own person row are left out.
  Future<List<OwnPracticeGroup>> getOwnGroups() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return const [];

      // SEC: cross-tenant by design – only the user's own memberships.
      final memberships = await supabase
          .from('tenantUsers')
          .select('tenantId')
          .eq('userId', userId);
      final tenantIds = <int>{
        for (final m in memberships as List)
          if ((m['tenantId'] as num?) != null) (m['tenantId'] as num).toInt(),
      }.toList();
      if (tenantIds.isEmpty) return const [];

      final tenants = await supabase
          .from('tenants')
          .select('id, type')
          .inFilter('id', tenantIds);
      final types = <int, String>{
        for (final t in tenants as List)
          if ((t['id'] as num?) != null) (t['id'] as num).toInt(): (t['type'] as String?) ?? '',
      };

      final groups = await Future.wait([
        for (final tenantId in tenantIds) _ownGroupOfTenant(userId, tenantId, types[tenantId] ?? ''),
      ]);
      return groups.whereType<OwnPracticeGroup>().toList();
    } catch (e, stack) {
      handleError(e, stack, 'getOwnGroups');
      rethrow;
    }
  }

  Future<OwnPracticeGroup?> _ownGroupOfTenant(String userId, int tenantId, String tenantType) async {
    // SEC: the person of the user in this tenant (tenantId + appId).
    final persons = await supabase
        .from('player')
        .select('id, pending, left, instrument')
        .eq('tenantId', tenantId)
        .eq('appId', userId);
    final rows = (persons as List).cast<Map<String, dynamic>>();
    final personId = CrossTenantService.pickPersonIdForTenant(rows);
    if (personId == null) return null;
    final person = rows.firstWhere((r) => (r['id'] as num?)?.toInt() == personId);
    final groupId = (person['instrument'] as num?)?.toInt();
    if (groupId == null) return OwnPracticeGroup(tenantId: tenantId, tenantType: tenantType);

    final group = await supabase
        .from('instruments')
        .select('name, synonyms, maingroup')
        .eq('tenantId', tenantId)
        .eq('id', groupId)
        .maybeSingle();
    return OwnPracticeGroup(
      tenantId: tenantId,
      tenantType: tenantType,
      groupName: group?['name'] as String?,
      groupSynonyms: group?['synonyms'] as String?,
      isLeaderGroup: group?['maingroup'] == true,
    );
  }
}
