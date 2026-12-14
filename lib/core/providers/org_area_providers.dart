import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/supabase_config.dart' show AccountScopeKey, currentAuthUserIdProvider;
import '../../data/models/org_area/org_area.dart';
import '../../data/repositories/org_area_repository.dart';
import '../../data/repositories/org_share_repository.dart';
import 'tenant_providers.dart';

// ---------------------------------------------------------------------------
// Bereich „Organisation“: read-only overview for organisation leads.
// ---------------------------------------------------------------------------

/// Organisations the signed-in account leads (empty for everybody else).
final myAdminOrgsProvider = FutureProvider<List<OrgAreaOrg>>((ref) async {
  final userId = ref.watch(currentAuthUserIdProvider);
  if (userId == null) return const [];
  try {
    return await ref.watch(orgAreaRepositoryProvider).getMyOrgs();
  } catch (_) {
    // Server without the org area (SQL not applied yet): no entry, no error.
    return const [];
  }
});

/// One organisation the signed-in account leads, null when it leads none.
final adminOrgByIdProvider = FutureProvider.family<OrgAreaOrg?, int>((ref, orgId) async {
  final orgs = await ref.watch(myAdminOrgsProvider.future);
  for (final o in orgs) {
    if (o.id == orgId) return o;
  }
  return null;
});

/// Groups of an organisation (stable order = colour per group).
final orgAreaGroupsProvider = FutureProvider.family<List<OrgAreaGroup>, int>((ref, orgId) async {
  ref.watch(currentAuthUserIdProvider);
  return ref.watch(orgAreaRepositoryProvider).getGroups(orgId);
});

/// Key of [orgAreaEventsProvider]: organisation and day range (inclusive).
typedef OrgAreaRange = ({int orgId, DateTime from, DateTime to});

/// Termine of all sharing groups of an organisation in a day range.
final orgAreaEventsProvider = FutureProvider.family<List<OrgAreaEvent>, OrgAreaRange>((ref, key) async {
  ref.watch(currentAuthUserIdProvider);
  final from = DateTime(key.from.year, key.from.month, key.from.day);
  final to = DateTime(key.to.year, key.to.month, key.to.day, 23, 59, 59);
  return ref.watch(orgAreaRepositoryProvider).getEvents(key.orgId, from, to);
});

/// Members of all sharing groups, merged into persons.
final orgAreaMembersProvider = FutureProvider.family<List<OrgAreaPerson>, int>((ref, orgId) async {
  ref.watch(currentAuthUserIdProvider);
  final members = await ref.watch(orgAreaRepositoryProvider).getMembers(orgId);
  return OrgAreaPerson.merge(members);
});

/// Key of [orgAreaMemberDetailProvider]: organisation and the person's
/// membership ids, sorted and joined (stable for the family cache).
typedef OrgAreaMemberKey = ({int orgId, String playerIds});

/// Attendance details of one person across the groups of the organisation.
final orgAreaMemberDetailProvider =
    FutureProvider.autoDispose.family<List<OrgAreaMemberDetail>, OrgAreaMemberKey>((ref, key) async {
  ref.watch(currentAuthUserIdProvider);
  final ids = [for (final s in key.playerIds.split(',')) if (int.tryParse(s) case final id?) id];
  if (ids.isEmpty) return const [];
  return ref.watch(orgAreaRepositoryProvider).getMemberDetail(key.orgId, ids);
});

/// Organisation leads of an organisation.
final orgAreaAdminsProvider = FutureProvider.family<List<OrgAreaAdmin>, int>((ref, orgId) async {
  ref.watch(currentAuthUserIdProvider);
  return ref.watch(orgAreaRepositoryProvider).getAdmins(orgId);
});

/// Result of adding an organisation lead.
enum OrgAdminAddResult { added, notFound, failed }

/// Mutations: organisation leads.
class OrgAdminsNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  Future<OrgAdminAddResult> add(int orgId, String email) async {
    state = const AsyncValue.loading();
    try {
      final ok = await ref.read(orgAreaRepositoryProvider).addAdmin(orgId, email);
      state = const AsyncValue.data(null);
      ref.invalidate(orgAreaAdminsProvider(orgId));
      return ok ? OrgAdminAddResult.added : OrgAdminAddResult.notFound;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      return OrgAdminAddResult.failed;
    }
  }

  /// False when it failed or [userId] is the last organisation lead.
  Future<bool> remove(int orgId, String userId) async {
    state = const AsyncValue.loading();
    try {
      final ok = await ref.read(orgAreaRepositoryProvider).removeAdmin(orgId, userId);
      state = const AsyncValue.data(null);
      ref.invalidate(orgAreaAdminsProvider(orgId));
      ref.invalidate(myAdminOrgsProvider);
      return ok;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      return false;
    }
  }
}

final orgAdminsNotifierProvider = NotifierProvider<OrgAdminsNotifier, AsyncValue<void>>(
  OrgAdminsNotifier.new,
);

/// Organisation leads remove groups from the organisation.
class OrgGroupsNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  /// False when it failed.
  Future<bool> remove(int orgId, int tenantId) async {
    state = const AsyncValue.loading();
    try {
      await ref.read(orgAreaRepositoryProvider).removeGroup(orgId, tenantId);
      state = const AsyncValue.data(null);
      ref.invalidate(orgAreaGroupsProvider(orgId));
      ref.invalidate(orgAreaMembersProvider(orgId));
      ref.invalidate(orgAreaEventsProvider);
      ref.invalidate(myAdminOrgsProvider);
      return true;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      return false;
    }
  }
}

final orgGroupsNotifierProvider = NotifierProvider<OrgGroupsNotifier, AsyncValue<void>>(
  OrgGroupsNotifier.new,
);

// ---------------------------------------------------------------------------
// Freigaben of the current group (Gruppe › Organisation › Übersicht).
// ---------------------------------------------------------------------------

/// Initialized org share repository with tenant context
final orgShareRepositoryWithTenantProvider = Provider<OrgShareRepository>((ref) {
  final tenant = ref.watch(currentTenantIdProvider);
  return ref.watch(orgShareRepositoryForTenantProvider(tenant));
});

/// TENANT_BIND: one immutable [OrgShareRepository] per tenant and account.
final orgShareRepositoryForTenantProvider = Provider.family<OrgShareRepository, int?>((ref, tenantId) {
  final userId = ref.watch(currentAuthUserIdProvider);
  return ref.watch(_orgShareRepositoryForAccountProvider((tenantId: tenantId, userId: userId)));
});

final _orgShareRepositoryForAccountProvider = Provider.family<OrgShareRepository, AccountScopeKey>((ref, key) {
  final repo = OrgShareRepository(ref);
  if (key.tenantId != null) repo.bindTenantId(key.tenantId!);
  return repo;
});

/// Freigabe of the current group and its Termin-Arten.
final orgShareSettingsProvider = FutureProvider<OrgShareSettings?>((ref) async {
  final repo = ref.watch(orgShareRepositoryWithTenantProvider);
  if (!repo.hasTenantId) return null;
  return repo.getSettings();
});

/// Organisation setting of one Termin of the current group.
final eventOrgShareProvider = FutureProvider.family<({bool? showInOrg, bool typeHidden})?, int>((ref, attendanceId) async {
  final repo = ref.watch(orgShareRepositoryWithTenantProvider);
  if (!repo.hasTenantId) return null;
  return repo.getEventSetting(attendanceId);
});

/// Mutations of the Freigaben.
class OrgShareNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  Future<bool> _run(Future<void> Function(OrgShareRepository repo) action, List<ProviderOrFamily> invalidate) async {
    state = const AsyncValue.loading();
    try {
      final repo = ref.read(orgShareRepositoryWithTenantProvider);
      if (!repo.hasTenantId) throw StateError('no tenant');
      await action(repo);
      state = const AsyncValue.data(null);
      for (final p in invalidate) {
        ref.invalidate(p);
      }
      return true;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      return false;
    }
  }

  Future<bool> setShareWithOrg(bool value) =>
      _run((repo) => repo.setShareWithOrg(value), [orgShareSettingsProvider]);

  Future<bool> setTypeHidden(String typeId, bool hidden) =>
      _run((repo) => repo.setTypeHidden(typeId, hidden), [orgShareSettingsProvider, eventOrgShareProvider]);

  Future<bool> setEventShowInOrg(int attendanceId, bool? value) =>
      _run((repo) => repo.setEventShowInOrg(attendanceId, value), [eventOrgShareProvider(attendanceId)]);
}

final orgShareNotifierProvider = NotifierProvider<OrgShareNotifier, AsyncValue<void>>(
  OrgShareNotifier.new,
);
