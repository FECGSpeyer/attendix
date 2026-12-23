import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/providers/attendance_providers.dart';
import '../../../../core/providers/attendance_type_providers.dart';
import '../../../../core/config/supabase_config.dart' show currentAuthUserIdProvider;
import '../../../../core/providers/player_providers.dart' show playerRepositoryWithTenantProvider;
import '../../../../core/providers/profile_providers.dart' show ownProfileProvider;
import '../../../../core/providers/tenant_providers.dart' show currentTenantProvider, userTenantsProvider;
import '../../../../core/providers/realtime_providers.dart';
import '../../../../core/providers/role_permission_providers.dart';
import '../../../../core/providers/signout_providers.dart';
import '../../../../core/utils/event_list_utils.dart';
import '../../../../data/models/attendance/attendance.dart';
import '../../../../data/models/person/person.dart';
import '../../../../data/models/tenant/tenant.dart';
import '../../../../data/repositories/player_repository.dart' show playerRepositoryForTenantProvider;
import '../../../../data/repositories/sign_in_out_repository.dart'
    show CrossTenantPersonAttendance;
import '../../../../l10n/l10n.dart';
import '../../../people/person_stats.dart';

/// REDESIGN: data of "Heute". Only reads through the existing
/// `…RepositoryWithTenantProvider`s (no new queries, no writes).

/// The own Termine as "Meine Termine" lists them (Ionic `applyDutyView`):
/// duty Termine without an own assignment are left out, they are taken over
/// through the duty process (`duty_take`), never answered with "Dabei".
/// Refresh by invalidating [signoutDataProvider].
final rdSignoutDataProvider = FutureProvider<SignoutData>((ref) async {
  final data = await ref.watch(signoutDataProvider.future);
  return applySignoutDutyView(data, useDutyView: false);
});

/// The Termin of the "Nächster Termin" card on "Heute": the next one the
/// person is part of. With `show_all_attendances` the list also holds Termine
/// of the instance without the person (e.g. an info entry for those not
/// invited on the same day); those only lead when no own Termin is upcoming.
CrossTenantPersonAttendance? rdTodayFocus(SignoutData data) {
  final all = data.allUpcoming;
  for (final att in all) {
    if (att.isMember) return att;
  }
  return all.isEmpty ? null : all.first;
}

/// Answers for one Termin, split like the "Heute" card
/// ("24 zugesagt · 3 entschuldigt · 2 später · 5 offen").
@immutable
class RdStatusCounts {
  const RdStatusCounts({
    this.present = 0,
    this.lateAnnounced = 0,
    this.excused = 0,
    this.absent = 0,
    this.open = 0,
  });

  /// Zugesagt / anwesend (incl. "verspätet" once recorded).
  final int present;

  /// "Kommt später" (Verspätung angekündigt).
  final int lateAnnounced;

  /// Entschuldigt / abgemeldet.
  final int excused;

  /// Unentschuldigt gefehlt.
  final int absent;

  /// No answer yet.
  final int open;

  int get total => present + lateAnnounced + excused + absent + open;

  factory RdStatusCounts.fromStatuses(Iterable<AttendanceStatus> statuses) {
    var present = 0, late = 0, excused = 0, absent = 0, open = 0;
    for (final s in statuses) {
      switch (s) {
        case AttendanceStatus.present:
        case AttendanceStatus.late:
          present++;
        case AttendanceStatus.lateExcused:
          late++;
        case AttendanceStatus.excused:
          excused++;
        case AttendanceStatus.absent:
          absent++;
        case AttendanceStatus.neutral:
          open++;
      }
    }
    return RdStatusCounts(
      present: present,
      lateAnnounced: late,
      excused: excused,
      absent: absent,
      open: open,
    );
  }
}

/// Answers of one Termin; reloads on realtime changes of the attendances.
final rdAttendanceCountsProvider =
    FutureProvider.autoDispose.family<RdStatusCounts, int>((ref, attendanceId) async {
  ref.watch(attendanceRefetchCounter);
  final repo = ref.watch(attendanceRepositoryWithTenantProvider);
  if (!repo.hasTenantId) return const RdStatusCounts();
  final rows = await repo.getPersonAttendancesForAttendances([attendanceId]);
  return RdStatusCounts.fromStatuses(rows.map((r) => r.status));
});

/// Persons of [rows] still without an answer, as known in [people]
/// (active members), sorted by group and name (UX D2). In a duty Termin
/// stand-ins without a duty_state are not asked (see `duty_utils.dart`).
List<Person> rdOpenPersons(Iterable<PersonAttendance> rows, List<Person> people, {bool duty = false}) {
  final open = {
    for (final r in rows)
      if (r.status == AttendanceStatus.neutral && r.personId != null && !(duty && r.dutyState == null)) r.personId!,
  };
  return people.where((p) => p.id != null && open.contains(p.id)).toList()
    ..sort((a, b) {
      final g = (a.groupName ?? '').compareTo(b.groupName ?? '');
      if (g != 0) return g;
      return '${a.firstName} ${a.lastName}'.compareTo('${b.firstName} ${b.lastName}');
    });
}

/// Who has not answered [attendanceId] yet ("6 offen" on Heute, UX D2).
/// A Helfer limited to the own group gets only that group, like the list of
/// the Termin page: "Offene erinnern" then reminds nobody else.
final rdOpenPersonsProvider = FutureProvider.autoDispose.family<List<Person>, int>((ref, attendanceId) async {
  ref.watch(attendanceRefetchCounter);
  final repo = ref.watch(attendanceRepositoryWithTenantProvider);
  if (!repo.hasTenantId) return const [];
  final people = await ref.watch(realtimePlayersProvider.future);
  final types = await ref.watch(attendanceTypesProvider.future);
  // Watched and awaited, so a type change of the Termin (realtime) is seen.
  // A Termin or type that is not known counts as duty: then stand-ins are
  // left out rather than reminded by mistake. Termine without a type (old
  // data) are never duty Termine.
  final all = await ref.watch(realtimeAttendanceListProvider.future);
  final attendance = all.where((a) => a.id == attendanceId).firstOrNull;
  final typeId = attendance?.typeId;
  final duty = attendance == null ||
      (typeId != null && (types.where((t) => t.id == typeId).firstOrNull?.dutyMode ?? true));
  final rows = await repo.getPersonAttendancesForAttendances([attendanceId]);
  final open = rdOpenPersons(rows, people, duty: duty);
  // An unknown scope (error) counts as "nobody", as everywhere else.
  AttendanceGroupScope scope;
  try {
    scope = await ref.watch(attendanceGroupScopeProvider.future);
  } catch (_) {
    scope = const AttendanceGroupScope.denied();
  }
  return scope.isAll ? open : open.where((p) => scope.allowsGroup(p.instrument)).toList();
});

/// Title, time and place of a Termin for the cards of "Heute".
@immutable
class RdEventInfo {
  const RdEventInfo({
    required this.title,
    required this.start,
    this.timeRange = '',
    this.place = '',
  });

  final String title;

  /// Start (date plus start time when known).
  final DateTime? start;

  /// "19:30–21:30" or ''.
  final String timeRange;
  final String place;
}

/// Card data of [attendance]: typeInfo, else the type name (also for types
/// that hide their name in lists), else "Termin".
RdEventInfo rdEventInfo(Attendance attendance, AttendanceType? type) {
  final info = attendance.typeInfo;
  final title = info != null && info.isNotEmpty
      ? info
      : (type?.name.isNotEmpty == true
          ? type!.name
          : l10nWithoutContext.attendanceEventFallback);
  final startTime = attendance.startTime ?? type?.startTime;
  return RdEventInfo(
    title: title,
    start: rdStartOf(attendance.date, startTime),
    timeRange: EventListUtils.timeRange(startTime, attendance.endTime ?? type?.endTime),
    place: attendance.place ?? '',
  );
}

/// Ionic `show_all_attendances_info_text` (with its default): hint below
/// Termine the person is not part of.
String rdNotMemberInfo(Tenant? tenant) {
  final text = tenant?.showAllAttendancesInfoText;
  return text != null && text.isNotEmpty ? text : EventListUtils.defaultShowAllInfoText;
}

/// Answer deadline that is still ahead (UX S5); null without one or once
/// it has passed (then [EventListUtils.deadlineText] says "abgelaufen").
DateTime? rdOpenDeadline(String? deadline, {DateTime? now}) {
  final local = EventListUtils.deadlineLocal(deadline);
  if (local == null || (now ?? DateTime.now()).isAfter(local)) return null;
  return local;
}

/// Less than a day left until [deadline].
bool rdDeadlineUrgent(DateTime deadline, {DateTime? now}) =>
    deadline.difference(now ?? DateTime.now()) < const Duration(hours: 24);

/// "Fr 2.11., 18:00".
String rdDeadlineLabel(DateTime deadline) {
  final day = DateFormat.E(currentIntlLocale()).format(deadline).replaceAll('.', '');
  return '$day ${DateFormat('d.M.').format(deadline)}, ${DateFormat('HH:mm').format(deadline)}';
}

/// [date] plus "HH:mm" [time] in local time.
DateTime? rdStartOf(String? date, String? time) {
  final day = EventListUtils.parse(date);
  if (day == null) return null;
  final match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(time ?? '');
  if (match == null) return DateTime(day.year, day.month, day.day);
  return DateTime(
    day.year,
    day.month,
    day.day,
    int.parse(match.group(1)!),
    int.parse(match.group(2)!),
  );
}

/// Type of [attendance] from the loaded types.
final rdAttendanceTypeProvider =
    Provider.autoDispose.family<AttendanceType?, String?>((ref, typeId) {
  if (typeId == null) return null;
  final types = ref.watch(attendanceTypesProvider).valueOrNull ?? const [];
  return types.where((t) => t.id == typeId).firstOrNull;
});

/// The own attendance rate of the season in the current group, counted
/// exactly like on the person page ([computePersonAttendanceStats]) and in
/// the Mitglieder list, so "Mehr" shows the number the leads see. Null
/// without an own person or before the first Termin that counts.
final rdOwnSeasonRateProvider = FutureProvider.autoDispose<int?>((ref) async {
  ref.watch(attendanceRefetchCounter);
  final repo = ref.watch(playerRepositoryWithTenantProvider);
  final tenant = ref.watch(currentTenantProvider);
  final person = (await ref.watch(ownProfileProvider.future))?.person;
  final id = person?.id;
  if (!repo.hasTenantId || tenant?.id == null || id == null || person?.tenantId != tenant!.id) return null;
  final rows = await repo.getPersonAttendanceStatsRows(id);
  final stats = computePersonAttendanceStats(
    rows,
    now: DateTime.now(),
    windowStart: personAttendanceWindowStart(seasonStart: tenant.seasonStart),
    shiftExcusedAsPresent: tenant.shiftExcusedAsPresent,
  );
  return (stats['counted'] ?? 0) == 0 ? null : stats['percentage'];
});

/// The own season rate in one of the user's other groups ("Mehr",
/// "Andere Gruppen anzeigen"). [percent] is null while nothing counts yet.
class OwnGroupRate {
  const OwnGroupRate({required this.tenant, required this.attended, required this.counted});

  final Tenant tenant;
  final int attended;
  final int counted;

  int? get percent => counted == 0 ? null : (attended / counted * 100).round();
}

/// Whether [tenant] is another group where the user is a member (player or
/// helper, like the own rate in the current group) – the groups
/// [rdOwnOtherGroupRatesProvider] lists.
bool isOwnRateGroup(Tenant tenant, int? currentTenantId) =>
    tenant.id != null &&
    tenant.id != currentTenantId &&
    Role.fromValue(tenant.role ?? 99).canSeeSelfServiceTab &&
    tenant.role != Role.applicant.value;

/// The own rate in every OTHER group where the user is a member, counted
/// like [rdOwnSeasonRateProvider] but with that group's season start,
/// settings and role, in the order of "Meine Gruppen". Only groups with an
/// own active person; each query is bound to that group's tenantId. A group
/// that fails to load is left out; when every group fails, the error is
/// thrown so the page says so instead of "not a member".
final rdOwnOtherGroupRatesProvider = FutureProvider.autoDispose<List<OwnGroupRate>>((ref) async {
  ref.watch(attendanceRefetchCounter);
  final userId = ref.watch(currentAuthUserIdProvider);
  final currentId = ref.watch(currentTenantProvider)?.id;
  if (userId == null) return const [];
  final tenants = await ref.watch(userTenantsProvider.future);
  final others = [for (final t in tenants) if (isOwnRateGroup(t, currentId)) t];
  final now = DateTime.now();
  Object? lastError;
  var failed = 0;
  final rates = await Future.wait(others.map((tenant) async {
    try {
      final repo = ref.read(playerRepositoryForTenantProvider(tenant.id));
      final person = await repo.getPlayerByAppId(userId);
      final id = person?.id;
      // Pending or archived: no member rate there.
      if (id == null || person!.pending || (person.left?.isNotEmpty ?? false)) return null;
      final rows = await repo.getPersonAttendanceStatsRows(id, viewerRole: Role.fromValue(tenant.role ?? 99));
      final stats = computePersonAttendanceStats(
        rows,
        now: now,
        windowStart: personAttendanceWindowStart(seasonStart: tenant.seasonStart),
        shiftExcusedAsPresent: tenant.shiftExcusedAsPresent,
      );
      return OwnGroupRate(tenant: tenant, attended: stats['attended'] ?? 0, counted: stats['counted'] ?? 0);
    } catch (e) {
      failed++;
      lastError = e;
      return null;
    }
  }));
  if (others.isNotEmpty && failed == others.length) throw lastError!;
  return [for (final r in rates) if (r != null) r];
});
