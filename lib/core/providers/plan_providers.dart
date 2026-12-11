import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/organisation/organisation.dart';
import '../config/supabase_config.dart';
import '../../data/models/plan/plan.dart';
import '../../data/repositories/org_plan_repository.dart';
import '../../data/repositories/plan_repository.dart';
import '../utils/attendance_percentage_utils.dart' show attendanceListStartDate;
import '../utils/archived_attendance.dart';
import '../utils/plan_utils.dart';
import 'organisation_providers.dart';
import 'tenant_providers.dart';
import '../../l10n/l10n.dart';

// ORG_PLANS: providers for Ablaufpläne, Org-Pläne and planning templates.

/// PlanRepository with tenant set
final planRepositoryWithTenantProvider = Provider<PlanRepository>((ref) {
  final tenant = ref.watch(currentTenantIdProvider);
  return ref.watch(planRepositoryForTenantProvider(tenant));
});

/// TENANT_BIND: one immutable [PlanRepository] per tenant (`bindTenantId`),
/// so a tenant switch never changes the tenant of a running flow and
/// cross-tenant work uses its own bound instance. `null` (no tenant)
/// yields an unbound instance with `hasTenantId == false`.
///
/// SOL_FIX15: the instance also follows the signed-in account, so every
/// provider built on it reloads on an account switch (RLS results and
/// role-dependent data never outlive the account that loaded them).
final planRepositoryForTenantProvider =
    Provider.family<PlanRepository, int?>((ref, tenantId) {
  final userId = ref.watch(currentAuthUserIdProvider);
  return ref.watch(
      _planRepositoryForAccountProvider((tenantId: tenantId, userId: userId)));
});

final _planRepositoryForAccountProvider =
    Provider.family<PlanRepository, AccountScopeKey>((ref, key) {
  final repo = PlanRepository(ref);
  if (key.tenantId != null) repo.bindTenantId(key.tenantId!);
  return repo;
});

/// Termine of the current season with their plans (newest first)
final planAttendancesProvider = FutureProvider<List<PlanAttendance>>((ref) async {
  final repo = ref.watch(planRepositoryWithTenantProvider);
  if (!repo.hasTenantId) return [];
  final seasonStart = ref.watch(currentTenantProvider.select((t) => t?.seasonStart));
  // Ionic getAttendance → filterArchivedForRole (only admin/responsible
  // see archived Termine in the Ablaufplan editor).
  final includeArchived = canSeeArchivedAttendances(ref.watch(currentRoleProvider));
  return repo.getPlanAttendances(since: attendanceListStartDate(seasonStart), includeArchived: includeArchived);
});

/// The Termine from the stored date [from] on, nearest first, without plans
/// (see [PlanRepository.getComingPlanAttendances]). Read anew whenever it is
/// needed again: a Termin created or moved since shows up.
final comingPlanAttendancesProvider = FutureProvider.autoDispose.family<List<PlanAttendance>, String>((ref, from) async {
  final repo = ref.watch(planRepositoryWithTenantProvider);
  if (!repo.hasTenantId) return [];
  return repo.getComingPlanAttendances(from: from);
});

/// One Termin with its plans
final planAttendanceByIdProvider = FutureProvider.family<PlanAttendance?, int>((ref, id) async {
  final repo = ref.watch(planRepositoryWithTenantProvider);
  // Archived Termine only for admin/responsible (repository check by role).
  ref.watch(currentRoleProvider);
  if (!repo.hasTenantId) return null;
  return repo.getPlanAttendanceById(id);
});

/// Attendance types with their planning settings
final planAttendanceTypesProvider = FutureProvider<List<PlanAttendanceType>>((ref) async {
  final repo = ref.watch(planRepositoryWithTenantProvider);
  if (!repo.hasTenantId) return [];
  return repo.getPlanAttendanceTypes();
});

/// Saved Programmblock templates of the instance
final planBlockTemplatesProvider = FutureProvider<List<PlanBlockTemplate>>((ref) async {
  final repo = ref.watch(planRepositoryWithTenantProvider);
  if (!repo.hasTenantId) return [];
  return repo.getBlockTemplates();
});

/// Ad-hoc plans created by the current user ("Meine Pläne")
/// SOL_FIX14: keyed on the signed-in account (not only the tenant), so an
/// account switch never shows the previous account's plans and edit keys.
final mySharedPlansProvider = FutureProvider<List<SharedPlan>>((ref) async {
  final userId = ref.watch(currentAuthUserIdProvider);
  final repo = ref.watch(planRepositoryWithTenantProvider);
  if (userId == null) return const [];
  final plans = await repo.getMySharedPlans();
  return plans.where((p) => p.creatorUserId == userId).toList();
});

/// One entry of the Org-Pläne list: a Termin flagged as org plan or an ad-hoc plan.
class OrgPlanEntry {
  const OrgPlanEntry.attendance(PlanAttendance this.attendance)
      : sharedPlan = null,
        groupName = null;
  const OrgPlanEntry.adHoc(SharedPlan this.sharedPlan, {this.groupName}) : attendance = null;

  final PlanAttendance? attendance;
  final SharedPlan? sharedPlan;

  /// Ad-hoc plans: name of the group that added the plan to the organisation
  /// (null when unknown, e.g. plans added before this was stored).
  final String? groupName;

  bool get isAdHoc => sharedPlan != null;

  String get date => attendance?.date ?? sharedPlan?.date ?? '';

  DateTime? get dateTime => DateTime.tryParse(date);

  Plan get plan => attendance?.plan ??
      Plan(
        time: sharedPlan?.time ?? '',
        end: sharedPlan?.endTime ?? '',
        fields: sharedPlan?.fields ?? const [],
        title: sharedPlan?.planTitle,
      );

  String get title {
    if (attendance != null) {
      final t = attendance!.plan?.title;
      if (t != null && t.isNotEmpty) return t;
      final info = attendance!.typeInfo;
      if (info != null && info.isNotEmpty) return info;
      return l10nWithoutContext.plansPlan; // P10_SELF_PLAN: Ionic plans.plan
    }
    final t = sharedPlan?.planTitle;
    return (t != null && t.isNotEmpty) ? t : l10nWithoutContext.plansPlan;
  }

  String get tenantLabel {
    if (attendance != null) return attendance!.tenantName ?? '';
    final g = groupName;
    return g != null && g.isNotEmpty ? g : l10nWithoutContext.plansOrgPlan;
  }

  int get fieldCount => plan.fields.length;

  /// Same entry? (for realtime updates)
  String get key => attendance != null ? 'att-${attendance!.id}' : 'adhoc-${sharedPlan!.id}';
}

/// Splits org plan entries into upcoming (today or later, ascending) and past (descending).
({List<OrgPlanEntry> upcoming, List<OrgPlanEntry> past}) splitOrgPlanEntries(
  List<OrgPlanEntry> entries, [
  DateTime? now,
]) {
  final n = now ?? DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  final sorted = [...entries]
    ..sort((a, b) => (a.dateTime ?? DateTime(0)).compareTo(b.dateTime ?? DateTime(0)));
  bool isPast(OrgPlanEntry e) {
    final d = e.dateTime;
    if (d == null) return false;
    return DateTime(d.year, d.month, d.day).isBefore(today);
  }

  return (
    upcoming: sorted.where((e) => !isPast(e)).toList(),
    past: sorted.where(isPast).toList().reversed.toList(),
  );
}

/// Org plans of the current organisation (Termine + ad-hoc plans)
final orgPlansProvider = FutureProvider<List<OrgPlanEntry>>((ref) async {
  ref.watch(currentAuthUserIdProvider); // SOL_FIX15: reload per account
  final org = await ref.watch(currentOrganisationProvider.future);
  if (org?.id == null) return [];
  final repo = ref.watch(orgPlanRepositoryProvider);
  final results = await Future.wait([
    repo.getOrgPlans(org!.id!),
    repo.getAdHocOrgPlans(org.id!).catchError((_) => <({SharedPlan plan, int? tenantId})>[]),
    repo.getOrgTenantNames(org.id!).catchError((_) => <int, String>{}),
  ]);
  final attendances = results[0] as List<PlanAttendance>;
  final adHoc = results[1] as List<({SharedPlan plan, int? tenantId})>;
  final names = results[2] as Map<int, String>;
  return [
    ...attendances.where((a) => a.plan != null).map(OrgPlanEntry.attendance),
    for (final a in adHoc)
      OrgPlanEntry.adHoc(a.plan, groupName: a.tenantId == null ? null : names[a.tenantId]),
  ];
});

/// Mutations for planning settings (block templates, org templates, org settings)
class PlanSettingsNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  Future<bool> _run(Future<void> Function() action, {List<ProviderOrFamily> invalidate = const []}) async {
    state = const AsyncValue.loading();
    try {
      await action();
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

  /// Saves the block templates of the instance (admins only)
  Future<bool> saveBlockTemplates(List<PlanBlockTemplate> templates) {
    return _saveBlockTemplatesWith(
        ref.read(planRepositoryWithTenantProvider), templates);
  }

  /// SOL_FIX7: writes [templates] through the repository [repo] that was
  /// bound before the caller's first await, so the read (current templates)
  /// and the write always hit the same tenant even if the user switches
  /// tenants in between.
  Future<bool> _saveBlockTemplatesWith(
      PlanRepository repo, List<PlanBlockTemplate> templates) {
    return _run(
      () => repo.saveBlockTemplates(templates),
      invalidate: [planBlockTemplatesProvider],
    );
  }

  /// Saves (or replaces by name) a block of [fields] as template.
  Future<bool> saveBlockAsTemplate(List<PlanField> fields, String headId) async {
    final repo = ref.read(planRepositoryWithTenantProvider);
    if (!repo.hasTenantId) return false;
    final existing = await repo.getBlockTemplates();
    final template = PlanUtils.blockTemplateFrom(fields, headId);
    final others = existing.where((t) => t.name != template.name).toList();
    return _saveBlockTemplatesWith(repo, [...others, template]);
  }

  Future<bool> deleteBlockTemplate(String id) async {
    final repo = ref.read(planRepositoryWithTenantProvider);
    if (!repo.hasTenantId) return false;
    final existing = await repo.getBlockTemplates();
    return _saveBlockTemplatesWith(
        repo, existing.where((t) => t.id != id).toList());
  }

  Future<bool> setTypeDefaultOrgPlan(String typeId, bool value) {
    return _run(
      () => ref.read(planRepositoryWithTenantProvider).setTypeDefaultOrgPlan(typeId, value),
      invalidate: [planAttendanceTypesProvider],
    );
  }

  /// [expectedOrgId]: write only when that organisation is still the
  /// current one (a caller that built the data for it).
  Future<bool> _updateOrg(
    Future<Organisation> Function(OrgPlanRepository repo, int orgId) action, {
    int? expectedOrgId,
  }) async {
    final org = await ref.read(currentOrganisationProvider.future);
    if (org?.id == null) return false;
    if (expectedOrgId != null && org!.id != expectedOrgId) return false;
    return _run(
      () => action(ref.read(orgPlanRepositoryProvider), org!.id!),
      invalidate: [currentOrganisationProvider],
    );
  }

  Future<bool> updatePlanningTemplates(List<Plan> templates) =>
      _updateOrg((repo, id) => repo.updatePlanningTemplates(id, templates));

  final Map<int, Future<bool>> _defaultFieldsRunning = {};
  final Map<int, Future<bool>> _defaultFieldsQueued = {};
  final Map<int, List<PlanField>> _defaultFieldsNext = {};

  /// Writes the Standardfelder of organisation [orgId] serialized: one
  /// request runs, at most one waits and then sends the newest list, so a
  /// slow older write can never overwrite a newer one. Callers pass the
  /// organisation id they captured up front (also usable from `dispose()`).
  Future<bool> saveDefaultFields(int orgId, List<PlanField> fields) {
    final running = _defaultFieldsRunning[orgId];
    if (running == null) return _writeDefaultFields(orgId, fields);
    _defaultFieldsNext[orgId] = fields;
    // A failed write never blocks the queue.
    return _defaultFieldsQueued[orgId] ??= running.catchError((_) => false).then((_) {
      _defaultFieldsQueued.remove(orgId);
      return _writeDefaultFields(orgId, _defaultFieldsNext.remove(orgId)!);
    });
  }

  Future<bool> _writeDefaultFields(int orgId, List<PlanField> fields) {
    // Started on the next event-loop turn: callers may be in a widget's
    // `dispose()`, where changing provider state synchronously is not allowed.
    final write = Future<bool>(() => _run(
          () => ref.read(orgPlanRepositoryProvider).updateDefaultFields(orgId, fields),
          invalidate: [currentOrganisationProvider],
        )).catchError((Object _) => false);
    _defaultFieldsRunning[orgId] = write;
    write.whenComplete(() {
      if (identical(_defaultFieldsRunning[orgId], write)) _defaultFieldsRunning.remove(orgId);
    });
    return write;
  }

  Future<bool> updateOrgName(String name) => _updateOrg((repo, id) => repo.updateOrgName(id, name));

  /// Ionic 4.17.10 `db.updateOrgGemeindeApp` (Gemeinde App section).
  Future<bool> updateOrgGemeindeApp(Map<String, dynamic> updates) =>
      _updateOrg((repo, id) => repo.updateOrgGemeindeApp(id, updates));

  /// Saves org person fields and removes values of deleted fields.
  /// [orgId]: the organisation the caller built [fields] for; nothing is
  /// written when another one is current by then.
  Future<bool> updateOrgExtraFields(List<OrgExtraField> fields, List<String> deletedFieldIds, {int? orgId}) =>
      _updateOrg((repo, id) async {
        final org = await repo.updateOrgExtraFields(id, fields);
        await repo.deletePersonFieldValues(id, deletedFieldIds);
        return org;
      }, expectedOrgId: orgId);

  Future<String?> generatePublicPlanKey() async {
    final org = await ref.read(currentOrganisationProvider.future);
    if (org?.id == null) return null;
    final key = PlanUtils.randomKey(16);
    final ok = await _run(
      () => ref.read(orgPlanRepositoryProvider).generatePublicPlanKey(org!.id!, key),
      invalidate: [currentOrganisationProvider],
    );
    return ok ? key : null;
  }

  Future<bool> revokePublicPlanKey() async {
    final org = await ref.read(currentOrganisationProvider.future);
    if (org?.id == null) return false;
    return _run(
      () => ref.read(orgPlanRepositoryProvider).revokePublicPlanKey(org!.id!),
      invalidate: [currentOrganisationProvider],
    );
  }

  Future<bool> deleteAdHocOrgPlan(String planId) async {
    final org = await ref.read(currentOrganisationProvider.future);
    if (org?.id == null) return false;
    return _run(
      () => ref.read(orgPlanRepositoryProvider).deleteAdHocOrgPlan(org!.id!, planId),
      invalidate: [orgPlansProvider, mySharedPlansProvider],
    );
  }
}

final planSettingsNotifierProvider =
    NotifierProvider<PlanSettingsNotifier, AsyncValue<void>>(PlanSettingsNotifier.new);
