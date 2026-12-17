import 'package:flutter/foundation.dart';

import '../../../core/services/holiday_service.dart' show Holiday;
import '../../../core/utils/event_list_utils.dart';
import '../../../data/models/attendance/attendance.dart';

/// REDESIGN: rules of "Zu erledigen" and "Nächste Termine" on the desktop
/// "Heute" of Dirigent and Verantwortlich (pure, see `leader_today_desktop.dart`).

/// Open answers become a task this long before the answer deadline (without
/// a deadline: before the Termin starts).
const rdRemindWindow = Duration(days: 7);

/// Whether the open answers of a Termin belong in "Zu erledigen": there are
/// open answers the Termin expects, and its answer deadline (without one:
/// its start) is still ahead and at most [rdRemindWindow] away. After the
/// deadline nobody can answer any more: no task. The next Termin is left out by the caller: its
/// card has its own "Erinnern".
bool rdNeedsReminder({
  required DateTime? start,
  required String? deadline,
  required int open,
  required bool expectsAnswers,
  DateTime? now,
}) {
  if (open <= 0 || !expectsAnswers) return false;
  final n = now ?? DateTime.now();
  final due = EventListUtils.deadlineLocal(deadline) ?? start;
  if (due == null || !due.isAfter(n)) return false;
  return due.difference(n) <= rdRemindWindow;
}

/// One line of "Nächste Termine": a Termin, a holiday or the name of a new
/// month.
@immutable
class RdUpcomingEntry {
  const RdUpcomingEntry.event(Attendance this.attendance)
      : holiday = null,
        month = null;
  const RdUpcomingEntry.holiday(Holiday this.holiday)
      : attendance = null,
        month = null;
  const RdUpcomingEntry.month(DateTime this.month)
      : attendance = null,
        holiday = null;

  final Attendance? attendance;
  final Holiday? holiday;

  /// First day of the month that starts here.
  final DateTime? month;
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// The Termine after the next one ([later], soonest first, at most [max]),
/// with the holidays that touch their span in date order and a month line
/// where the month changes (counted from [after], the next Termin's day).
/// A holiday that already runs today stands first; one that ended or starts
/// after the last listed Termin is left out.
List<RdUpcomingEntry> rdUpcomingEntries(
  List<Attendance> later, {
  List<Holiday> holidays = const [],
  DateTime? after,
  int max = 3,
  DateTime? now,
}) {
  final today = _day(now ?? DateTime.now());
  final events = [
    for (final a in later.take(max))
      if (EventListUtils.parse(a.date) case final d?) (day: _day(d), attendance: a),
  ];
  if (events.isEmpty) return const [];
  final last = events.last.day;
  final shown = [
    for (final h in holidays)
      if (!_day(h.endDate).isBefore(today) && !_day(h.startDate).isAfter(last)) h,
  ]..sort((a, b) => a.startDate.compareTo(b.startDate));

  final result = <RdUpcomingEntry>[];
  var month = after == null ? null : DateTime(after.year, after.month);
  var h = 0;
  void newMonth(DateTime day) {
    final m = DateTime(day.year, day.month);
    final current = month;
    if (current != null && !m.isAfter(current)) return;
    if (current != null) result.add(RdUpcomingEntry.month(m));
    month = m;
  }

  for (final e in events) {
    // Holidays that start on or before this Termin come first; one that
    // starts in a new month stands below that month's name.
    while (h < shown.length && !_day(shown[h].startDate).isAfter(e.day)) {
      final start = _day(shown[h].startDate);
      if (!start.isBefore(today)) newMonth(start);
      result.add(RdUpcomingEntry.holiday(shown[h++]));
    }
    newMonth(e.day);
    result.add(RdUpcomingEntry.event(e.attendance));
  }
  return result;
}
