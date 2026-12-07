import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/providers/attendance_providers.dart';
import '../../../../core/providers/attendance_type_providers.dart';
import '../../../../core/providers/realtime_providers.dart';
import '../../../../core/utils/event_list_utils.dart';
import '../../../../core/constants/enums.dart';
import '../../../../l10n/l10n.dart';
import '../../../../data/models/attendance/attendance.dart';
import '../../../today/data/providers/today_providers.dart';
import '../../../../core/logic/dates.dart';
import '../event_phase.dart';

/// REDESIGN: data of the "Termine" tab. Only reads through the existing
/// `…RepositoryWithTenantProvider`s (no new tables, no writes).

/// Answers of all upcoming Termine of the list, loaded with one query
/// (like `attendanceListStatusCountsProvider`, but split like the cards).
///
/// Kept for a few minutes after the Termine tab closes: coming back shows
/// the last numbers at once (realtime keeps them fresh meanwhile) instead of
/// loading placeholders on every visit.
final rdUpcomingCountsProvider =
    FutureProvider.autoDispose<Map<int, RdStatusCounts>>((ref) async {
  final link = ref.keepAlive();
  Timer? release;
  ref.onCancel(() => release = Timer(const Duration(minutes: 5), link.close));
  ref.onResume(() => release?.cancel());
  ref.onDispose(() => release?.cancel());
  ref.watch(attendanceRefetchCounter);
  // Refetch only when the set of upcoming Termine changes.
  // Watch the types too, so the list is recomputed once they are loaded.
  final types = ref.watch(attendanceTypesProvider).valueOrNull ?? const <AttendanceType>[];
  final key = ref.watch(realtimeAttendanceListProvider.select((v) =>
      rdUpcoming(v.valueOrNull ?? const <Attendance>[], types: types)
          .map((a) => a.id)
          .whereType<int>()
          .join(',')));
  if (key.isEmpty) return const {};
  final ids = key.split(',').map(int.parse).toList();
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
    for (final e in byAttendance.entries) e.key: RdStatusCounts.fromStatuses(e.value),
  };
});

/// Days of [a]: its own `duration_days`, else the default of its all-day
/// type from [types] (see [rdEffectiveDurationDays]).
int? rdAttendanceDurationDays(Attendance a, List<AttendanceType> types) {
  final type = a.typeId == null ? null : types.where((t) => t.id == a.typeId).firstOrNull;
  return rdEffectiveDurationDays(a.durationDays,
      typeAllDay: type?.allDay ?? false, typeDurationDays: type?.durationDays);
}

/// Start of [a] for sorting: its own time, else the time of its type from
/// [types] (like the cards show it), so "Probe" at the type's 19:30 does
/// not sort before "Konzert 18:00" on the same day.
DateTime? rdSortStartOf(Attendance a, List<AttendanceType> types) {
  final type = a.typeId == null ? null : types.where((t) => t.id == a.typeId).firstOrNull;
  return rdStartOf(a.date, a.startTime ?? type?.startTime);
}

/// Upcoming (not ended) Termine, soonest first. [types] give all-day
/// Termine without own `duration_days` the length of their type.
List<Attendance> rdUpcoming(List<Attendance> all, {DateTime? now, List<AttendanceType> types = const []}) {
  final current = now ?? DateTime.now();
  DateTime keyOf(Attendance a) => rdSortStartOf(a, types) ?? DateTime(9999);
  return all
      .where((a) => !EventListUtils.hasEnded(a.date, rdAttendanceDurationDays(a, types), now: current))
      .toList()
    ..sort((a, b) => keyOf(a).compareTo(keyOf(b)));
}

/// Termine that ended within the last [days] days, oldest first (UX D4).
List<Attendance> rdRecentPast(List<Attendance> all,
    {DateTime? now, int days = 14, List<AttendanceType> types = const []}) {
  final current = now ?? DateTime.now();
  final from = DateTime(current.year, current.month, current.day).subtract(Duration(days: days));
  DateTime keyOf(Attendance a) => rdSortStartOf(a, types) ?? DateTime(1970);
  return all
      .where((a) => EventListUtils.hasEnded(a.date, rdAttendanceDurationDays(a, types), now: current) && !keyOf(a).isBefore(from))
      .toList()
    ..sort((a, b) => keyOf(a).compareTo(keyOf(b)));
}

/// Ids of [ids] (kept in order) where someone still has no status. In
/// duty Termine ([dutyIds]) stand-ins without a duty_state stay neutral on
/// purpose (see `duty_utils.dart`) and do not count.
List<int> rdUnrecordedIds(List<int> ids, Iterable<PersonAttendance> rows, {Set<int> dutyIds = const {}}) {
  final open = {
    for (final r in rows)
      if (r.status == AttendanceStatus.neutral &&
          r.attendanceId != null &&
          !(dutyIds.contains(r.attendanceId) && r.dutyState == null))
        r.attendanceId!,
  };
  return [for (final id in ids) if (open.contains(id)) id];
}

/// "Termine noch nicht erfasst" on Heute (UX D4): Termine of the last two
/// weeks that are over but still have people without a status. One query
/// for all of them, like [rdUpcomingCountsProvider].
final rdUnrecordedProvider = FutureProvider.autoDispose<List<int>>((ref) async {
  ref.watch(attendanceRefetchCounter);
  final allTypes = ref.watch(attendanceTypesProvider).valueOrNull ?? const <AttendanceType>[];
  final recent = ref.watch(realtimeAttendanceListProvider.select((v) => rdRecentPast(v.valueOrNull ?? const <Attendance>[], types: allTypes)
      .map((a) => a.id)
      .whereType<int>()
      .join(',')));
  if (recent.isEmpty) return const [];
  final ids = recent.split(',').map(int.parse).toList();
  final repo = ref.watch(attendanceRepositoryWithTenantProvider);
  if (!repo.hasTenantId) return const [];
  final types = await ref.watch(attendanceTypesProvider.future);
  final dutyTypes = {for (final t in types) if (t.dutyMode) t.id};
  final all = ref.read(realtimeAttendanceListProvider).valueOrNull ?? const <Attendance>[];
  final dutyIds = {
    for (final a in all)
      if (a.id != null && ids.contains(a.id) && dutyTypes.contains(a.typeId)) a.id!,
  };
  return rdUnrecordedIds(ids, await repo.getPersonAttendancesForAttendances(ids), dutyIds: dutyIds);
});

/// Ended Termine, newest first.
List<Attendance> rdPast(List<Attendance> all, {DateTime? now, List<AttendanceType> types = const []}) {
  final current = now ?? DateTime.now();
  DateTime keyOf(Attendance a) => rdSortStartOf(a, types) ?? DateTime(1970);
  return all
      .where((a) => EventListUtils.hasEnded(a.date, rdAttendanceDurationDays(a, types), now: current))
      .toList()
    ..sort((a, b) => keyOf(b).compareTo(keyOf(a)));
}

/// Average attendance of [past] Termine with a percentage (Ø in the
/// "Vergangen" segment); null without any.
double? rdAveragePercentage(List<Attendance> past) {
  final values = past.map((a) => a.percentage).whereType<double>().toList();
  if (values.isEmpty) return null;
  return values.reduce((a, b) => a + b) / values.length;
}

/// Section of the Termin list: "Diese Woche", "Nächste Woche" or one month.
@immutable
class RdEventSection<T> {
  const RdEventSection({required this.thisWeek, this.nextWeek = false, this.month, required this.items});

  /// "Diese Woche" (upcoming: until Sunday of the calendar week; past: the
  /// last 7 days).
  final bool thisWeek;

  /// "Nächste Woche" (upcoming only: Monday to Sunday after this week).
  final bool nextWeek;

  /// First day of the month of this section (null for the week sections).
  final DateTime? month;
  final List<T> items;
}

/// Groups [items] (already sorted) into "Diese Woche", "Nächste Woche"
/// (upcoming) and months. The weeks are calendar weeks (Monday to Sunday):
/// on a Saturday "Diese Woche" no longer holds next Thursday.
/// Heading of a [section] of [rdGroupEvents]: "Diese Woche" ("Letzte 7
/// Tage" when [past]), "Nächste Woche" or the month (with the year outside
/// the current year).
String rdEventSectionTitle(AppLocalizations l10n, RdEventSection<Object?> section, {required bool past}) {
  final month = section.month;
  if (section.thisWeek) return past ? l10n.redesignEventsLastWeek : l10n.redesignTodayThisWeek;
  if (section.nextWeek) return l10n.rdTextNextWeek;
  return DateFormat(month!.year == DateTime.now().year ? 'MMMM' : 'MMMM y', currentIntlLocale()).format(month);
}

List<RdEventSection<T>> rdGroupEvents<T>(
  List<T> items,
  String? Function(T) dateOf, {
  bool past = false,
  DateTime? now,
}) {
  final current = now ?? DateTime.now();
  final today = DateTime(current.year, current.month, current.day);
  final sections = <RdEventSection<T>>[];
  final week = <T>[];
  final nextWeek = <T>[];
  // Days until Sunday of this week.
  final toSunday = DateTime.sunday - today.weekday;
  final byMonth = <DateTime, List<T>>{};
  final monthOrder = <DateTime>[];
  for (final item in items) {
    final d = EventListUtils.parse(dateOf(item));
    if (d == null) continue;
    final day = DateTime(d.year, d.month, d.day);
    final diff = rdDaysBetween(today, day);
    // Upcoming: running multi-day Termine that started earlier count as
    // this week too.
    final inWeek = past ? (diff >= -7 && diff <= 0) : diff <= toSunday;
    if (inWeek) {
      week.add(item);
      continue;
    }
    if (!past && diff <= toSunday + 7) {
      nextWeek.add(item);
      continue;
    }
    final month = DateTime(d.year, d.month);
    if (!byMonth.containsKey(month)) monthOrder.add(month);
    byMonth.putIfAbsent(month, () => []).add(item);
  }
  if (week.isNotEmpty) sections.add(RdEventSection(thisWeek: true, items: week));
  if (nextWeek.isNotEmpty) sections.add(RdEventSection(thisWeek: false, nextWeek: true, items: nextWeek));
  for (final m in monthOrder) {
    sections.add(RdEventSection(thisWeek: false, month: m, items: byMonth[m]!));
  }
  return sections;
}
