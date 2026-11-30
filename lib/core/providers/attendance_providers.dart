import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../utils/event_list_utils.dart';
import '../utils/archived_attendance.dart';
import '../utils/attendance_percentage_utils.dart' show attendanceListStartDate;
import '../config/supabase_config.dart';
import '../constants/enums.dart';
import '../../data/models/attendance/attendance.dart';
import '../../data/repositories/repositories.dart';
import 'attendance_type_providers.dart';
import 'realtime_providers.dart';
import 'tenant_providers.dart';
import 'role_permission_providers.dart';
import '../../l10n/l10n.dart';

/// Initialized attendance repository with tenant context
/// SOL_FIX1: per-tenant immutable instance, so a tenant switch never
/// changes the tenant of an operation that is already running.
final attendanceRepositoryWithTenantProvider = Provider<AttendanceRepository>((ref) {
  final tenant = ref.watch(currentTenantIdProvider);
  return ref.watch(attendanceRepositoryForTenantProvider(tenant));
});

/// Provider for attendance list
final attendancesProvider = FutureProvider<List<Attendance>>((ref) async {
  final repo = ref.watch(attendanceRepositoryWithTenantProvider);
  
  if (!repo.hasTenantId) return [];
  
  // PARITY_A (R1): Ionic att-list getAttendance(false, ...) -> all Termine
  // after getCurrentAttDate() (season start, fallback 2023-01-01).
  final tenant = ref.watch(currentTenantProvider);
  return repo.getAttendances(
    since: AttendanceRepository.currentAttDate(tenant?.seasonStart),
  );
});

/// Provider for upcoming attendances
final upcomingAttendancesProvider = FutureProvider<List<Attendance>>((ref) async {
  final repo = ref.watch(attendanceRepositoryWithTenantProvider);
  
  if (!repo.hasTenantId) return [];
  
  return repo.getUpcomingAttendances();
});

/// Provider for a single attendance by ID
final attendanceByIdProvider = FutureProvider.family<Attendance?, int>((ref, id) async {
  final repo = ref.watch(attendanceRepositoryWithTenantProvider);
  
  if (!repo.hasTenantId) return null;
  
  return repo.getAttendanceById(id);
});

/// Provider for person attendances by person ID
final personAttendancesProvider = FutureProvider.family<List<PersonAttendance>, int>((ref, personId) async {
  ref.watch(attendanceRefetchCounter);
  final repo = ref.watch(attendanceRepositoryWithTenantProvider);
  
  if (!repo.hasTenantId) return [];
  
  return repo.getPersonAttendancesForPerson(personId);
});

/// Termintyp filter of the attendance list (Ionic att-list `filterTypeId`).
/// `null` = "Alle anzeigen".
/// Reset on tenant switch (type ids are tenant specific).
final attendanceListTypeFilterProvider = StateProvider<String?>((ref) {
  ref.watch(currentTenantIdProvider);
  return null;
});

/// Ionic 4.17.24 att-list `showArchived`: archived Termine are hidden in the
/// list until "Archivierte anzeigen" is switched on (admins/responsible).
final attendanceListShowArchivedProvider = StateProvider<bool>((ref) {
  ref.watch(currentTenantIdProvider);
  // A role change switches it off again (only admins/responsible may see
  // archived Termine).
  ref.watch(currentRoleProvider);
  return false;
});

/// Status counts (anwesend / entschuldigt / abwesend) of one Termin, used by
/// the "Heute / Nächster Termin" card (Ionic att-list getStatusCounts).
final attendanceStatusCountsProvider =
    FutureProvider.autoDispose.family<AttendanceStatusCounts, int>((ref, attendanceId) async {
  ref.watch(attendanceRefetchCounter);
  final repo = ref.watch(attendanceRepositoryWithTenantProvider);
  if (!repo.hasTenantId) return const AttendanceStatusCounts();
  final rows = await repo.getPersonAttendancesForAttendances([attendanceId]);
  return AttendanceStatusCounts.fromStatuses(rows.map((r) => r.status));
});

/// Counts like Ionic getStatusCounts: Verspätet counts as present,
/// Verspätet entschuldigt as excused.
class AttendanceStatusCounts {
  const AttendanceStatusCounts({
    this.present = 0,
    this.excused = 0,
    this.absent = 0,
    this.total = 0,
  });

  factory AttendanceStatusCounts.fromStatuses(Iterable<AttendanceStatus> statuses) {
    var present = 0, excused = 0, absent = 0, total = 0;
    for (final s in statuses) {
      total++;
      switch (s) {
        case AttendanceStatus.present:
        case AttendanceStatus.late:
          present++;
        case AttendanceStatus.excused:
        case AttendanceStatus.lateExcused:
          excused++;
        case AttendanceStatus.absent:
          absent++;
        default:
          break;
      }
    }
    return AttendanceStatusCounts(
      present: present,
      excused: excused,
      absent: absent,
      total: total,
    );
  }

  final int present;
  final int excused;
  final int absent;

  /// All persons of the Termin (Ionic `att.persons.length`).
  final int total;
}

/// Key of [attendanceListStatusCountsProvider]: the ids of the Termine a
/// list shows, "id,id,…".
String attendanceStatusCountsKey(Iterable<Attendance> shown) =>
    shown.map((a) => a.id).whereType<int>().join(',');

// UX_ATT: status counts of the Termine a list shows, loaded with one query
// (Ionic att-list getCountText "{present} von {total} anwesend").
// PERF: only the shown rows (the past preview), not every Termin since 2023 –
// that was one person_attendances row per member and Termin on each visit
// of the Termine tab.
final attendanceListStatusCountsProvider = FutureProvider.autoDispose
    .family<Map<int, AttendanceStatusCounts>, String>((ref, key) async {
  // Membership and status changes can leave the percentage unchanged.
  ref.watch(attendanceRefetchCounter);
  final ids = key.isEmpty
      ? const <int>[]
      : key.split(',').map(int.tryParse).whereType<int>().toList();
  // Also reload when the shown percentages change without a realtime event.
  final shown = ids.toSet();
  ref.watch(realtimeAttendanceListProvider.select((v) =>
      (v.valueOrNull ?? const <Attendance>[])
          .where((a) => shown.contains(a.id))
          .map((a) => '${a.id}:${a.percentage}')
          .join(',')));
  if (ids.isEmpty) return const {};
  final repo = ref.watch(attendanceRepositoryWithTenantProvider);
  if (!repo.hasTenantId) return const {};
  final rows = await repo.getPersonAttendancesForAttendances(ids);
  final byAttendance = <int, List<AttendanceStatus>>{};
  for (final r in rows) {
    final id = r.attendanceId;
    if (id == null) continue;
    byAttendance.putIfAbsent(id, () => []).add(r.status);
  }
  return {
    for (final id in ids)
      id: AttendanceStatusCounts.fromStatuses(byAttendance[id] ?? const []),
  };
});
// END ATT_DETAIL

/// Data class for categorized attendances (memoized)
class CategorizedAttendances {
  final Attendance? current;
  final List<Attendance> upcoming;
  final List<Attendance> past;

  /// Ionic 4.17.24: archived Termine of the type filter (hidden or not).
  final int archivedCount;

  /// Past Termine of the type filter incl. archived ones – archived Termine
  /// still count in the average (Ionic `pastForAverage`).
  final List<Attendance> pastForAverage;

  const CategorizedAttendances({
    this.current,
    required this.upcoming,
    required this.past,
    this.archivedCount = 0,
    this.pastForAverage = const [],
  });
}

/// Provider that categorizes and sorts attendances (computed once per data change)
final categorizedAttendancesProvider = Provider<CategorizedAttendances>((ref) {
  final all = ref.watch(realtimeAttendanceListProvider).valueOrNull ?? [];
  // ATT_DETAIL: Termintyp filter of the list ("Alle anzeigen" = null)
  final typeFilter = ref.watch(attendanceListTypeFilterProvider);
  final byType =
      typeFilter == null ? all : all.where((a) => a.typeId == typeFilter).toList();
  // Ionic 4.17.24: archived Termine are hidden by default but keep counting
  // in the average.
  final showArchived = ref.watch(attendanceListShowArchivedProvider) &&
      canSeeArchivedAttendances(ref.watch(currentRoleProvider));
  final archivedCount = byType.where((a) => a.archived).length;
  final attendances = showArchived ? byType : byType.where((a) => !a.archived).toList();

  final now = DateTime.now();
  final pastForAverage = byType
      .where((a) => EventListUtils.hasEnded(a.date, a.durationDays, now: now))
      .toList();

  final upcoming = <Attendance>[];
  final past = <Attendance>[];

  for (final attendance in attendances) {
    final date = DateTime.tryParse(attendance.date);
    if (date == null) {
      past.add(attendance);
      continue;
    }
    // Multi-day Termine count as past only after their last day.
    if (EventListUtils.hasEnded(attendance.date, attendance.durationDays, now: now)) {
      past.add(attendance);
    } else {
      upcoming.add(attendance);
    }
  }

  // Sort once
  upcoming.sort((a, b) => a.date.compareTo(b.date));
  past.sort((a, b) => b.date.compareTo(a.date));

  // BL-013: Extract current without mutating the upcoming list
  Attendance? current;
  List<Attendance> remainingUpcoming;
  if (upcoming.isNotEmpty) {
    current = upcoming.first;
    remainingUpcoming = upcoming.sublist(1);
  } else {
    remainingUpcoming = [];
  }

  return CategorizedAttendances(
    current: current,
    upcoming: remainingUpcoming,
    past: past,
    archivedCount: archivedCount,
    pastForAverage: pastForAverage,
  );
});

/// Provider for average attendance percentage of past attendances
final averageAttendancePercentProvider = Provider<double?>((ref) {
  final categorized = ref.watch(categorizedAttendancesProvider);
  // BL-005: Include 0% attendances in average calculation (changed > 0 to != null)
  // LOGIC_SELF: duty Termine with nobody assigned have percentage == null
  // (attendanceListPercentage) and are left out like in Ionic applyAttendances.
  final pastAttendances = categorized.pastForAverage
      .where((a) => a.percentage != null)
      .toList();

  if (pastAttendances.isEmpty) return null;

  final sum = pastAttendances.fold<double>(
    0,
    (acc, a) => acc + (a.percentage ?? 0),
  );
  return sum / pastAttendances.length;
});

/// Provider for batch attendance percentages: `Map<personId, percentage>`
///
/// Watches [attendanceRefetchCounter] so realtime changes to
/// person_attendances automatically trigger a refetch.
/// Uses paginated fetching to avoid the Supabase default 1000-row limit.
/// Counts the current season; the people list can narrow it with
/// `attendanceRateFilterProvider` (see `listAttendancePercentagesProvider`).
final playerAttendancePercentagesProvider =
    FutureProvider<Map<int, int>>((ref) => loadAttendancePercentages(ref));

/// Attendance percentage per person for the Termine from [from] (default:
/// season start) up to [to] (default and at most: today), counting only
/// [typeId] when given (else the types with include_in_average).
Future<Map<int, int>> loadAttendancePercentages(
  Ref ref, {
  DateTime? from,
  DateTime? to,
  String? typeId,
}) async {
  // SOL_FIX16: RLS-filtered rows of the signed-in account; watched before
  // the first await (attendanceTypesProvider is only reached afterwards).
  ref.watch(currentAuthUserIdProvider);
  ref.watch(attendanceRefetchCounter);
  // Ionic `getAttendance()` → `filterArchivedForRole`: archived Termine only
  // count for admins/responsible.
  final showArchived = canSeeArchivedAttendances(ref.watch(currentRoleProvider));

  final supabase = ref.watch(supabaseClientProvider);
  final tenant = ref.watch(currentTenantProvider);
  if (tenant == null || tenant.id == null) return {};

  // Only count Termine before now (`computePersonAttendanceStats`), so a Termin
  // tomorrow does not affect percentages prematurely.
  final tomorrowAt = DateTime.now();
  // A range ending earlier: everything before the day after its end.
  final endDay = to == null ? null : DateTime(to.year, to.month, to.day + 1);
  final until = (endDay != null && endDay.isBefore(tomorrowAt) ? endDay : tomorrowAt).toUtc().toIso8601String();
  // Ionic getCurrentAttDate(): season start, fallback 2023-01-01.
  final since = from == null
      ? attendanceListStartDate(tenant.seasonStart)
      : DateTime(from.year, from.month, from.day).toUtc().toIso8601String();

  // Fetch all records using pagination to avoid the PostgREST 1000-row default limit.
  // A tenant with 50+ members and 25+ events easily exceeds 1000 person_attendances.
  const batchSize = 1000;
  final allAttendances = <dynamic>[];
  int offset = 0;

  while (true) {
    final query = supabase
        .from('person_attendances')
        .select('person_id, status, notes, duty_state, attendance:attendance_id!inner(date, tenantId, type_id, archived)')
        .eq('attendance.tenantId', tenant.id!)
        .lt('attendance.date', until)
        .gte('attendance.date', since);

    // SOL_FIX1: stable order, otherwise pages can overlap / skip rows.
    final batch = await query
        .order('id', ascending: true)
        .range(offset, offset + batchSize - 1);

    final rows = batch as List;
    allAttendances.addAll(rows);
    if (rows.length < batchSize) break;
    offset += batchSize;
  }

  // Only attendance types with include_in_average count (Ionic
  // Utils.getModifiedPlayersForList). Unknown types are excluded.
  // A chosen type counts on its own, like in the Auswertung.
  final types = await ref.watch(attendanceTypesProvider.future);
  final includedTypeIds = typeId != null
      ? {typeId}
      : types
          .where((t) => t.includeInAverage && t.id != null)
          .map((t) => t.id!)
          .toSet();
  // LOGIC_PEOPLE: duties only count for persons who were assigned
  // (Ionic: `type.duty_mode && !personAttendance.duty_state` → skip).
  final dutyTypeIds = types
      .where((t) => t.dutyMode && t.id != null)
      .map((t) => t.id!)
      .toSet();

  // Group by person_id
  final totals = <int, int>{};
  final attended = <int, int>{};

  for (final a in allAttendances) {
    final personId = a['person_id'] as int?;
    if (personId == null) continue;
    if (!showArchived &&
        isArchivedRow((a['attendance'] as Map?)?.cast<String, dynamic>())) {
      continue;
    }
    final rowType = (a['attendance'] as Map?)?['type_id']?.toString();
    if (rowType == null || !includedTypeIds.contains(rowType)) continue;
    final dutyState = a['duty_state'];
    if (dutyTypeIds.contains(rowType) &&
        (dutyState == null || (dutyState is String && dutyState.isEmpty))) {
      continue;
    }
    totals[personId] = (totals[personId] ?? 0) + 1;
    final status = a['status'] as int?;
    // BL-003: Use centralized definition for which statuses count as attended
    // SETTINGS2: shift_excused_as_present (Ionic getModifiedPlayersForList)
    if (AttendanceStatus.fromValue(status ?? 0).countsAsAttended(
      notes: a['notes'] as String?,
      shiftExcusedAsPresent: tenant.shiftExcusedAsPresent,
    )) {
      attended[personId] = (attended[personId] ?? 0) + 1;
    }
  }

  return totals.map((personId, total) {
    final att = attended[personId] ?? 0;
    final pct = total > 0 ? (att / total * 100).round() : 0;
    return MapEntry(personId, pct);
  });
}

/// Notifier for attendance mutations
class AttendanceNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  AttendanceRepository get _repo => ref.read(attendanceRepositoryWithTenantProvider);

  Future<Attendance?> createAttendance(Attendance attendance) async {
    final repo = _repo; // SOL_FIX4: bind the tenant repository before the first await.
    state = const AsyncValue.loading();
    try {
      // SOL_FIX2: resolved create permission (helpers: attendance_create).
      if (!await ref.read(canCreateAttendanceConfirmedProvider.future)) {
        throw StateError(l10nWithoutContext.attendanceFlutterNoPermission);
      }
      final result = await repo.createAttendance(attendance);
      state = const AsyncValue.data(null);
      ref.invalidate(attendancesProvider);
      ref.invalidate(upcomingAttendancesProvider);
      ref.read(attendanceRefetchCounter.notifier).state++;
      return result;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      return null;
    }
  }

  Future<Attendance?> updateAttendance(int id, Map<String, dynamic> updates) async {
    state = const AsyncValue.loading();
    try {
      final result = await _repo.updateAttendance(id, updates);
      state = const AsyncValue.data(null);
      ref.invalidate(attendancesProvider);
      ref.invalidate(attendanceByIdProvider(id));
      ref.read(attendanceRefetchCounter.notifier).state++;
      return result;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      return null;
    }
  }

  Future<void> deleteAttendance(int id) async {
    state = const AsyncValue.loading();
    try {
      await _repo.deleteAttendance(id);
      state = const AsyncValue.data(null);
      ref.invalidate(attendancesProvider);
      ref.invalidate(upcomingAttendancesProvider);
      ref.invalidate(playerAttendancePercentagesProvider);
      ref.read(attendanceRefetchCounter.notifier).state++;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> createPersonAttendances(List<PersonAttendance> records) async {
    state = const AsyncValue.loading();
    try {
      await _repo.createPersonAttendances(records);
      state = const AsyncValue.data(null);
      // Invalidate relevant providers
      for (final record in records) {
        if (record.attendanceId != null) {
          ref.invalidate(attendanceByIdProvider(record.attendanceId!));
        }
        if (record.personId != null) {
          ref.invalidate(personAttendancesProvider(record.personId!));
        }
      }
      ref.invalidate(playerAttendancePercentagesProvider);
      ref.read(attendanceRefetchCounter.notifier).state++;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<PersonAttendance?> updatePersonAttendance(
    String id, 
    int attendanceId,
    int personId,
    Map<String, dynamic> updates,
  ) async {
    state = const AsyncValue.loading();
    try {
      final result = await _repo.updatePersonAttendance(id, updates);
      state = const AsyncValue.data(null);
      ref.invalidate(attendanceByIdProvider(attendanceId));
      ref.invalidate(personAttendancesProvider(personId));
      ref.invalidate(playerAttendancePercentagesProvider);
      ref.read(attendanceRefetchCounter.notifier).state++;
      return result;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      return null;
    }
  }

  /// Batch update multiple person attendances with the same status
  Future<void> batchUpdatePersonAttendances(
    List<String> personAttendanceIds,
    int attendanceId,
    AttendanceStatus newStatus,
  ) async {
    state = const AsyncValue.loading();
    try {
      await _repo.batchUpdatePersonAttendances(personAttendanceIds, newStatus);
      state = const AsyncValue.data(null);
      ref.invalidate(attendanceByIdProvider(attendanceId));
      // LOGIC_ATT: Ionic never stores attendance.percentage (not a column in
      // the Ionic schema); the list computes it from the person rows.
      ref.invalidate(attendancesProvider);
      ref.invalidate(playerAttendancePercentagesProvider);
      ref.read(attendanceRefetchCounter.notifier).state++;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }
}

final attendanceNotifierProvider = NotifierProvider<AttendanceNotifier, AsyncValue<void>>(() {
  return AttendanceNotifier();
});
