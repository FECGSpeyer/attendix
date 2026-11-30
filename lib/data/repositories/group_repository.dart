import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/db_helpers.dart';
import '../models/instrument/instrument.dart';
import 'base_repository.dart';
import '../../l10n/l10n.dart';

/// Provider for GroupRepository
final groupRepositoryProvider = Provider<GroupRepository>((ref) {
  return GroupRepository(ref);
});

/// Repository for groups/instruments operations
class GroupRepository extends BaseRepository with TenantAwareRepository {
  GroupRepository(super.ref);

  /// Get all groups/instruments for the current tenant
  Future<List<Group>> getGroups() async {
    try {
      final response = await supabase
          .from('instruments')
          .select('*, categoryData:category(*)')
          .eq('tenantId', currentTenantId)
          .order('category', ascending: true)
          .order('sort_order', ascending: true, nullsFirst: false)
          .order('name', ascending: true);

      return (response as List)
          .map((e) => Group.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e, stack) {
      handleError(e, stack, 'getGroups');
      rethrow;
    }
  }

  /// Get groups as a map (id -> name)
  Future<Map<int, String>> getGroupsMap() async {
    try {
      final response = await supabase
          .from('instruments')
          .select('id, name')
          .eq('tenantId', currentTenantId);

      final map = <int, String>{};
      for (final row in response as List) {
        // DB_REVIEW_REST: instruments.name is nullable.
        map[row['id'] as int] = (row['name'] as String?) ?? '';
      }
      return map;
    } catch (e, stack) {
      handleError(e, stack, 'getGroupsMap');
      rethrow;
    }
  }

  /// Get the main group for the tenant
  Future<Group?> getMainGroup() async {
    try {
      final response = await supabase
          .from('instruments')
          .select('*')
          .eq('tenantId', currentTenantId)
          .eq('maingroup', true)
          .maybeSingle();

      if (response == null) return null;
      return Group.fromJson(response);
    } catch (e, stack) {
      handleError(e, stack, 'getMainGroup');
      rethrow;
    }
  }

  /// Get a single group by ID
  Future<Group?> getGroupById(int id) async {
    try {
      final response = await supabase
          .from('instruments')
          .select('*')
          .eq('id', id)
          .eq('tenantId', currentTenantId)
          .maybeSingle();

      if (response == null) return null;
      return Group.fromJson(response);
    } catch (e, stack) {
      handleError(e, stack, 'getGroupById');
      rethrow;
    }
  }

  /// Create a new group/instrument
  Future<Group> createGroup(Map<String, dynamic> data) async {
    ensureNotDemo('createGroup'); // DEMO_GUARD
    try {
      // Create a sanitized copy — don't mutate caller's map.
      // DB_FIX: only `instruments` columns (Ionic pickGroupFields).
      final sanitized = pickGroupFields(data);
      sanitized['tenantId'] = currentTenantId;
      sanitized.putIfAbsent('tuning', () => 'C');
      sanitized.putIfAbsent('clefs', () => ['g']);
      // Remove read-only fields that shouldn't be inserted
      sanitized.remove('id');
      sanitized.remove('created_at');
      sanitized.remove('categoryData');

      // RT-008: Use maybeSingle() to avoid StateError on empty result
      final response = await supabase
          .from('instruments')
          .insert(sanitized)
          .select()
          .maybeSingle();

      if (response == null) {
        throw RepositoryException(
          message: l10nWithoutContext.coreFlutterRepoGroupCreateFailed,
          operation: 'createGroup',
        );
      }
      return Group.fromJson(response);
    } catch (e, stack) {
      handleError(e, stack, 'createGroup');
      rethrow;
    }
  }

  /// Creates a catalog selection in one database transaction. The caller's
  /// maps are never modified; the main leadership group is kept separate.
  Future<List<Group>> createGroups(List<Map<String, dynamic>> rows) async {
    ensureNotDemo('createGroups');
    if (rows.isEmpty) return const [];
    final tenantId = currentTenantId;
    final sanitized = <Map<String, dynamic>>[];
    for (final row in rows) {
      final name = (row['name'] as String? ?? '').trim();
      if (name.isEmpty) throw ArgumentError.value(row['name'], 'name');
      final data = pickGroupFields(row)
        ..remove('id')
        ..remove('created_at')
        ..remove('legacyId')
        ..['name'] = name
        ..['tenantId'] = tenantId
        ..['maingroup'] = false;
      // Unknown tuning and unpitched percussion are intentionally not C/G.
      data.putIfAbsent('tuning', () => null);
      data.putIfAbsent('clefs', () => <String>[]);
      sanitized.add(data);
    }
    try {
      final response = await supabase.from('instruments').insert(sanitized).select();
      return (response as List).map((row) => Group.fromJson(row as Map<String, dynamic>)).toList();
    } catch (e, stack) {
      handleError(e, stack, 'createGroups');
      rethrow;
    }
  }

  /// Update a group
  Future<Group> updateGroup(int id, Map<String, dynamic> updates) async {
    ensureNotDemo('updateGroup'); // DEMO_GUARD
    try {
      // Remove read-only fields
      updates.remove('id');
      updates.remove('created_at');
      updates.remove('tenantId');
      updates.remove('categoryData');
      updates.remove('count');

      // RT-008: Use maybeSingle() to avoid StateError
      final response = await supabase
          .from('instruments')
          // DB_FIX: Ionic updateGroup → update(pickGroupFields(group))
          .update(pickGroupFields(updates))
          .eq('id', id)
          .eq('tenantId', currentTenantId)
          .select()
          .maybeSingle();

      if (response == null) {
        throw RepositoryException(
          message: l10nWithoutContext.coreFlutterRepoGroupNotFound(id),
          operation: 'updateGroup',
        );
      }
      return Group.fromJson(response);
    } catch (e, stack) {
      // Handle unique constraint violation (only one maingroup)
      if (e.toString().contains('23505')) {
        throw RepositoryException(
          message: l10nWithoutContext.svcOnlyOneMainGroup,
          operation: 'updateGroup',
          code: '23505',
        );
      }
      handleError(e, stack, 'updateGroup');
      rethrow;
    }
  }

  /// Sets `synonyms` only if it still is [expected] (compare-and-set), so
  /// two uploads learning terms at once never overwrite each other. Returns
  /// false when the value changed meanwhile (read again and retry).
  Future<bool> updateGroupSynonymsIfUnchanged(int id, {required String? expected, required String value}) async {
    ensureNotDemo('updateGroupSynonymsIfUnchanged'); // DEMO_GUARD
    try {
      var query = supabase
          .from('instruments')
          .update({'synonyms': value})
          .eq('id', id)
          .eq('tenantId', currentTenantId);
      query = expected == null ? query.isFilter('synonyms', null) : query.eq('synonyms', expected);
      final response = await query.select('id').maybeSingle();
      return response != null;
    } catch (e, stack) {
      handleError(e, stack, 'updateGroupSynonymsIfUnchanged');
      rethrow;
    }
  }

  /// Get count of players assigned to a group.
  /// LOGIC_SETTINGS: with [includeArchived] also archived (left) people count
  /// (Ionic instrument.page.ts:delete uses `getPlayers(true)`).
  Future<int> getPlayerCountInGroup(
    int groupId, {
    bool includeArchived = false,
  }) async {
    try {
      var query = supabase
          .from('player')
          .select('id')
          .eq('tenantId', currentTenantId)
          .eq('instrument', groupId)
          // Ionic getPlayers(): pending registrations are not counted
          .eq('pending', false);
      if (!includeArchived) {
        query = query.isFilter('left', null); // Only active players
      }
      final response = await query;

      return (response as List).length;
    } catch (e, stack) {
      handleError(e, stack, 'getPlayerCountInGroup');
      rethrow;
    }
  }

  /// Every person whose row still points at [groupId]: active, archived
  /// (left) and open registrations (pending). Each of them keeps the group
  /// from being deleted, so the group page lists them all.
  Future<List<GroupMemberRef>> getPeopleInGroup(int groupId) async {
    try {
      final response = await supabase
          .from('player')
          .select('id, firstName, lastName, left, pending')
          .eq('tenantId', currentTenantId)
          .eq('instrument', groupId)
          .order('lastName', ascending: true)
          .order('firstName', ascending: true);
      return (response as List)
          .map((e) => GroupMemberRef.fromRow(e as Map<String, dynamic>))
          .toList();
    } catch (e, stack) {
      handleError(e, stack, 'getPeopleInGroup');
      rethrow;
    }
  }

  /// Moves the people [personIds] from [fromGroupId] to [toGroupId]
  /// (archived people and open registrations too), so the old group can be
  /// deleted. Only rows that are still in [fromGroupId] are changed.
  Future<void> movePeopleToGroup({
    required List<int> personIds,
    required int fromGroupId,
    required int toGroupId,
  }) async {
    ensureNotDemo('movePeopleToGroup'); // DEMO_GUARD
    if (personIds.isEmpty || fromGroupId == toGroupId) return;
    try {
      // The target must be a group of this tenant.
      final target = await supabase
          .from('instruments')
          .select('id')
          .eq('id', toGroupId)
          .eq('tenantId', currentTenantId)
          .maybeSingle();
      if (target == null) {
        throw RepositoryException(
          message: 'Target group not found',
          operation: 'movePeopleToGroup',
        );
      }
      await supabase
          .from('player')
          .update({'instrument': toGroupId})
          .inFilter('id', personIds)
          .eq('instrument', fromGroupId)
          .eq('tenantId', currentTenantId);
    } catch (e, stack) {
      handleError(e, stack, 'movePeopleToGroup');
      rethrow;
    }
  }

  /// Get player counts for all groups in a single query
  Future<Map<int, int>> getPlayerCountsForGroups() async {
    try {
      final response = await supabase
          .from('player')
          .select('instrument')
          .eq('tenantId', currentTenantId)
          .isFilter('left', null)
          // Ionic instrument-list counts db.getPlayers() (left = null,
          // pending = false): pending registrations are not counted.
          .eq('pending', false)
          .not('instrument', 'is', null);

      final counts = <int, int>{};
      for (final row in response as List) {
        final groupId = row['instrument'] as int;
        counts[groupId] = (counts[groupId] ?? 0) + 1;
      }
      return counts;
    } catch (e, stack) {
      handleError(e, stack, 'getPlayerCountsForGroups');
      rethrow;
    }
  }

  /// Delete a group
  /// BL-008: Throws if players are still assigned to the group
  Future<void> deleteGroup(int id) async {
    ensureNotDemo('deleteGroup'); // DEMO_GUARD
    try {
      // BL-008: Check for assigned players before deletion
      // LOGIC_SETTINGS: archived people and open registrations block
      // deletion too (their rows still point at the group)
      final playerCount = (await getPeopleInGroup(id)).length;
      if (playerCount > 0) {
        throw RepositoryException(
          message: l10nWithoutContext.coreFlutterRepoGroupHasPlayers(playerCount),
          operation: 'deleteGroup',
          code: 'FK_VIOLATION',
        );
      }

      await supabase
          .from('instruments')
          .delete()
          .eq('id', id)
          .eq('tenantId', currentTenantId);
    } catch (e, stack) {
      handleError(e, stack, 'deleteGroup');
      rethrow;
    }
  }

  // --- Group Categories ---

  /// Get all group categories
  Future<List<GroupCategory>> getGroupCategories() async {
    try {
      final response = await supabase
          .from('group_categories')
          .select('*')
          .eq('tenant_id', currentTenantId)
          .order('sort_order', ascending: true, nullsFirst: false)
          .order('name', ascending: true);

      return (response as List)
          .map((e) => GroupCategory.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e, stack) {
      handleError(e, stack, 'getGroupCategories');
      rethrow;
    }
  }

  /// Create a group category
  Future<GroupCategory> createGroupCategory({
    required String name,
    int? sortOrder,
  }) async {
    ensureNotDemo('createGroupCategory'); // DEMO_GUARD
    try {
      // RT-008: Use maybeSingle() to avoid StateError
      final response = await supabase
          .from('group_categories')
          .insert({
            'name': name,
            'tenant_id': currentTenantId,
            if (sortOrder != null) 'sort_order': sortOrder,
          })
          .select()
          .maybeSingle();

      if (response == null) {
        throw RepositoryException(
          message: l10nWithoutContext.coreFlutterRepoCategoryCreateFailed,
          operation: 'createGroupCategory',
        );
      }
      return GroupCategory.fromJson(response);
    } catch (e, stack) {
      handleError(e, stack, 'createGroupCategory');
      rethrow;
    }
  }

  /// Update a group category
  Future<GroupCategory> updateGroupCategory(int id, Map<String, dynamic> updates) async {
    ensureNotDemo('updateGroupCategory'); // DEMO_GUARD
    try {
      updates.remove('id');
      updates.remove('created_at');
      updates.remove('tenant_id');

      // RT-008: Use maybeSingle() to avoid StateError
      final response = await supabase
          .from('group_categories')
          .update(updates)
          .eq('id', id)
          .eq('tenant_id', currentTenantId)
          .select()
          .maybeSingle();

      if (response == null) {
        throw RepositoryException(
          message: l10nWithoutContext.coreFlutterRepoCategoryNotFound(id),
          operation: 'updateGroupCategory',
        );
      }
      return GroupCategory.fromJson(response);
    } catch (e, stack) {
      handleError(e, stack, 'updateGroupCategory');
      rethrow;
    }
  }

  /// Persist sort_order values for instruments (id -> sort_order, null
  /// stays null). Ionic: instrument-list.page.ts saveOrder()
  Future<void> updateGroupSortOrders(Map<int, int?> sortOrders) async {
    ensureNotDemo('updateGroupSortOrders'); // DEMO_GUARD
    try {
      for (final entry in sortOrders.entries) {
        await supabase
            .from('instruments')
            .update({'sort_order': entry.value})
            .eq('id', entry.key)
            .eq('tenantId', currentTenantId);
      }
    } catch (e, stack) {
      handleError(e, stack, 'updateGroupSortOrders');
      rethrow;
    }
  }

  /// Persist sort_order values for group categories (id -> sort_order, null
  /// stays null). Ionic: group-category.service.ts updateGroupCategorySortOrder()
  Future<void> updateGroupCategorySortOrders(Map<int, int?> sortOrders) async {
    ensureNotDemo('updateGroupCategorySortOrders'); // DEMO_GUARD
    try {
      for (final entry in sortOrders.entries) {
        await supabase
            .from('group_categories')
            .update({'sort_order': entry.value})
            .eq('id', entry.key)
            .eq('tenant_id', currentTenantId);
      }
    } catch (e, stack) {
      handleError(e, stack, 'updateGroupCategorySortOrders');
      rethrow;
    }
  }

  /// Delete a group category
  Future<void> deleteGroupCategory(int id) async {
    ensureNotDemo('deleteGroupCategory'); // DEMO_GUARD
    try {
      await supabase
          .from('group_categories')
          .delete()
          .eq('id', id)
          .eq('tenant_id', currentTenantId);
    } catch (e, stack) {
      handleError(e, stack, 'deleteGroupCategory');
      rethrow;
    }
  }
}

/// A person that is or was in a group, as listed on the group page when the
/// group cannot be deleted.
class GroupMemberRef {
  const GroupMemberRef({
    required this.id,
    required this.firstName,
    required this.lastName,
    this.archived = false,
    this.pending = false,
  });

  factory GroupMemberRef.fromRow(Map<String, dynamic> row) => GroupMemberRef(
    id: row['id'] as int,
    firstName: (row['firstName'] as String?) ?? '',
    lastName: (row['lastName'] as String?) ?? '',
    archived: row['left'] != null,
    pending: row['pending'] == true,
  );

  final int id;
  final String firstName;
  final String lastName;

  /// Left the group (archived person).
  final bool archived;

  /// Registration not approved yet.
  final bool pending;

  String get name => '$firstName $lastName'.trim();
}
