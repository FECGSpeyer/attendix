import '../../../core/services/holiday_service.dart';
import '../../../core/utils/type_circle.dart';
import '../../../data/models/attendance/attendance.dart';
import '../../../data/models/person/person.dart';
import '../../../data/repositories/profile_repository.dart' show ProfileExtraField;
import '../../../core/logic/dates.dart';

/// REDESIGN: pure logic of "Termin anlegen" (canvas "TerminAnlegen").

/// Rhythm of the further dates of a new Termin. Single days are taken out
/// or added on top of it (see [rdChosenDates]).
enum RdRepeat { once, weekly, biweekly }

/// Abmeldeschluss options, relative to the start of each Termin. [custom]
/// is a picked date: its distance to the first Termin applies to each.
enum RdDeadline { none, hours24, days2, week, custom }

/// Most dates one "Anlegen" creates (guards against an endless series).
const rdMaxCreateDates = 60;

DateTime rdDay(DateTime d) => DateTime(d.year, d.month, d.day);

/// End of a series whose first day moved from [from] to [to]: the series
/// keeps its length in calendar days (also across a DST change), and never
/// ends before [to].
DateTime rdMovedSeriesEnd(DateTime from, DateTime to, DateTime until) {
  final end = rdAddDays(rdDay(until), rdDaysBetween(from, to));
  return end.isBefore(rdDay(to)) ? rdDay(to) : end;
}

/// [start] and every [everyWeeks] weeks after it up to [until] (inclusive),
/// at most [rdMaxCreateDates] days.
List<DateTime> rdRepeatDates(DateTime start, DateTime until, {int everyWeeks = 1}) {
  final first = rdDay(start);
  final last = rdDay(until);
  final step = everyWeeks < 1 ? 1 : everyWeeks;
  final result = <DateTime>[];
  for (var i = 0; result.length < rdMaxCreateDates; i++) {
    // Calendar arithmetic (not Duration) keeps the day across DST changes.
    final d = DateTime(first.year, first.month, first.day + i * 7 * step);
    if (d.isAfter(last)) break;
    result.add(d);
  }
  return result;
}

/// Days of [repeat] from [start] until [until], holidays left out when
/// [skipHolidays].
List<DateTime> rdRhythmDates(
  DateTime start,
  RdRepeat repeat,
  DateTime until, {
  bool skipHolidays = false,
  HolidayData holidays = const HolidayData(),
}) {
  if (repeat == RdRepeat.once) return [rdDay(start)];
  final all = rdRepeatDates(start, until, everyWeeks: repeat == RdRepeat.biweekly ? 2 : 1);
  return skipHolidays ? all.where((d) => rdHolidayOn(holidays, d) == null).toList() : all;
}

/// Days a Termin is created on: [rhythm] without the [removed] days, plus
/// the [added] ones, sorted, at most [rdMaxCreateDates].
List<DateTime> rdChosenDates(List<DateTime> rhythm, Set<DateTime> removed, Set<DateTime> added) {
  final days = <DateTime>{
    for (final d in rhythm)
      if (!removed.contains(rdDay(d))) rdDay(d),
    for (final d in added) rdDay(d),
  }.toList()..sort();
  return days.length > rdMaxCreateDates ? days.sublist(0, rdMaxCreateDates) : days;
}

/// Single days picked at once ("Mehrere Tage"): the first becomes the Datum
/// of the form, the others are added on top, at most [rdMaxCreateDates]
/// together. Null when nothing was picked.
({DateTime date, Set<DateTime> added})? rdSingleDays(Iterable<DateTime> picked) {
  final days = rdChosenDates(const [], const {}, picked.toSet());
  if (days.isEmpty) return null;
  return (date: days.first, added: days.skip(1).toSet());
}

/// Own changes that turn [rhythm] into [chosen]: rhythm days not chosen
/// and chosen days outside the rhythm.
({Set<DateTime> removed, Set<DateTime> added}) rdDateChanges(List<DateTime> rhythm, Iterable<DateTime> chosen) {
  final base = {for (final d in rhythm) rdDay(d)};
  final picked = {for (final d in chosen) rdDay(d)};
  return (removed: base.difference(picked), added: picked.difference(base));
}

/// Name of the public or school holiday on [day], or null.
String? rdHolidayOn(HolidayData data, DateTime day) {
  final d = rdDay(day);
  for (final h in [...data.publicHolidays, ...data.schoolHolidays]) {
    if (!d.isBefore(rdDay(h.startDate)) && !d.isAfter(rdDay(h.endDate))) return h.name;
  }
  return null;
}

/// Start of a Termin on [day] at [startTime] ('HH:mm', default 19:00).
DateTime rdStartOf(DateTime day, String? startTime) {
  final parts = (startTime ?? '').split(':');
  final h = parts.length >= 2 ? int.tryParse(parts[0]) : null;
  final m = parts.length >= 2 ? int.tryParse(parts[1]) : null;
  return DateTime(day.year, day.month, day.day, h ?? 19, m ?? 0);
}

/// Abmeldeschluss of a Termin on [day]; null for [RdDeadline.none] and for
/// a deadline that would already be over at [now] (no deadline then,
/// instead of one that blocks every signout right away). [customMinutes]:
/// minutes before the start for [RdDeadline.custom].
DateTime? rdDeadlineFor(
  RdDeadline option,
  DateTime day,
  String? startTime, {
  DateTime? now,
  int? customMinutes,
}) {
  final start = rdStartOf(day, startTime);
  final DateTime deadline;
  switch (option) {
    case RdDeadline.none:
      return null;
    case RdDeadline.hours24:
      deadline = DateTime(start.year, start.month, start.day - 1, start.hour, start.minute);
    case RdDeadline.days2:
      deadline = DateTime(start.year, start.month, start.day - 2, start.hour, start.minute);
    case RdDeadline.week:
      deadline = DateTime(start.year, start.month, start.day - 7, start.hour, start.minute);
    case RdDeadline.custom:
      if (customMinutes == null || customMinutes <= 0) return null;
      // Wall-clock arithmetic keeps the time across DST changes.
      deadline = DateTime(start.year, start.month, start.day, start.hour, start.minute - customMinutes);
  }
  return deadline.isBefore(now ?? DateTime.now()) ? null : deadline;
}

/// First of [dates] whose [option] deadline is already over at [now]
/// (null if none): creating would silently drop "Antwort bis" for it.
DateTime? rdDeadlinePassedOn(
  RdDeadline option,
  List<DateTime> dates,
  String? startTime, {
  DateTime? now,
  int? customMinutes,
}) {
  if (option == RdDeadline.none) return null;
  for (final day in dates) {
    if (rdDeadlineFor(option, day, startTime, now: now, customMinutes: customMinutes) == null) return day;
  }
  return null;
}

/// Persons a new Termin of [type] is created for, like the create write
/// path: active (not left, not pending, not paused), in the type's groups
/// (or named in [circlePersons], the type's single persons) and matching
/// its extra-field filter.
List<Person> rdInvitedPersons(
  List<Person> players,
  AttendanceType type,
  List<ProfileExtraField> extraFields, {
  List<int> circlePersons = const [],
}) {
  final groups = type.relevantGroups;
  final filter = type.additionalFieldsFilter;
  final key = filter?['key'] as String?;
  final option = filter?['option'];
  final field = key == null ? null : extraFields.where((f) => f.id == key).firstOrNull;
  return players.where((p) {
    if (p.paused || p.pending || (p.left != null && p.left!.isNotEmpty)) return false;
    if (!typeCircleCovers(groups, circlePersons, groupId: p.instrument, personId: p.id)) return false;
    if (key != null && option != null && field != null) {
      final value = p.additionalFields?[key] ?? field.defaultValue;
      if (value != option) return false;
    }
    return true;
  }).toList();
}

/// A "Vorlage": a kind of Termin the group created before, with its
/// title, times and place.
class RdCreateTemplate {
  const RdCreateTemplate({
    required this.type,
    required this.title,
    this.typeInfo,
    this.startTime,
    this.endTime,
    this.place,
    this.durationDays,
  });

  final AttendanceType type;

  /// Chip label: the Termin title, else the type name.
  final String title;
  final String? typeInfo;
  final String? startTime;
  final String? endTime;
  final String? place;
  final int? durationDays;

  /// A template made from the type alone (no Termin of it yet).
  factory RdCreateTemplate.ofType(AttendanceType type) => RdCreateTemplate(
        type: type,
        title: type.name,
        startTime: type.startTime,
        endTime: type.endTime,
        durationDays: type.allDay ? type.durationDays : null,
      );
}

/// Up to [limit] templates: the kinds of Termin (type + title) created most
/// often, using the newest Termin of each kind for times and place. Without
/// earlier Termine, the visible types themselves.
List<RdCreateTemplate> rdTemplates(
  List<Attendance> attendances,
  List<AttendanceType> types, {
  int limit = 4,
}) {
  final byId = {for (final t in types) if (t.id != null) t.id!: t};
  final counts = <String, int>{};
  final newest = <String, Attendance>{};
  for (final a in attendances) {
    final type = byId[a.typeId];
    if (type == null) continue;
    final info = (a.typeInfo ?? '').trim();
    final key = '${type.id}\u0000$info';
    counts[key] = (counts[key] ?? 0) + 1;
    final current = newest[key];
    if (current == null || a.date.compareTo(current.date) > 0) newest[key] = a;
  }
  if (counts.isEmpty) {
    return [for (final t in types.take(limit)) RdCreateTemplate.ofType(t)];
  }
  final keys = counts.keys.toList()
    ..sort((a, b) {
      final byCount = counts[b]!.compareTo(counts[a]!);
      return byCount != 0 ? byCount : newest[b]!.date.compareTo(newest[a]!.date);
    });
  final result = <RdCreateTemplate>[];
  final titles = <String>{};
  for (final key in keys) {
    final a = newest[key]!;
    final type = byId[a.typeId]!;
    final info = (a.typeInfo ?? '').trim();
    final title = info.isNotEmpty ? info : type.name;
    // Two kinds with the same label would be indistinguishable chips.
    if (!titles.add(title.toLowerCase())) continue;
    result.add(RdCreateTemplate(
      type: type,
      title: title,
      typeInfo: info.isEmpty ? null : info,
      startTime: a.startTime ?? type.startTime,
      endTime: a.endTime ?? type.endTime,
      place: (a.place ?? '').trim().isEmpty ? null : a.place!.trim(),
      durationDays: type.allDay ? (a.durationDays ?? type.durationDays) : null,
    ));
    if (result.length >= limit) break;
  }
  return result;
}

/// Places used before, most frequent first (at most [limit]).
List<String> rdRecentPlaces(List<Attendance> attendances, {int limit = 3}) {
  final counts = <String, int>{};
  final shown = <String, String>{};
  for (final a in attendances) {
    final place = (a.place ?? '').trim();
    if (place.isEmpty) continue;
    final key = place.toLowerCase();
    counts[key] = (counts[key] ?? 0) + 1;
    shown.putIfAbsent(key, () => place);
  }
  final keys = counts.keys.toList()..sort((a, b) => counts[b]!.compareTo(counts[a]!));
  return [for (final k in keys.take(limit)) shown[k]!];
}

int? _rdMinutes(String? hhmm) {
  final parts = (hhmm ?? '').split(':');
  if (parts.length < 2) return null;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null) return null;
  return h * 60 + m;
}

String _rdHhmm(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

/// True when [end] lies before [start] (both 'HH:mm'; missing = fine).
bool rdEndBeforeStart(String? start, String? end) {
  final s = _rdMinutes(start);
  final e = _rdMinutes(end);
  return s != null && e != null && e < s;
}

/// Beginn and Ende after the user picked [value] for one of them, so the
/// Ende never lies before the Beginn:
/// - a Beginn after the Ende moves the Ende along, keeping the former
///   duration (one hour when there was none), at most until 23:59;
/// - an Ende before the Beginn is refused: null.
({String? start, String? end})? rdPickedTimes({
  required String? start,
  required String? end,
  required bool pickedStart,
  required String value,
}) {
  if (!pickedStart) {
    return rdEndBeforeStart(start, value) ? null : (start: start, end: value);
  }
  final s = _rdMinutes(value);
  final e = _rdMinutes(end);
  if (s == null || e == null || e >= s) return (start: value, end: end);
  return (start: value, end: rdEndAfter(value, from: start, to: end));
}

/// The Ende for a Termin beginning at [start] ('HH:mm'), lasting as long as
/// [from]–[to] (one hour when that is no valid span), at most until 23:59.
String rdEndAfter(String start, {String? from, String? to}) {
  final s = _rdMinutes(start) ?? 0;
  final f = _rdMinutes(from);
  final t = _rdMinutes(to);
  final duration = f != null && t != null && t >= f ? t - f : 60;
  final end = s + duration;
  return _rdHhmm(end > 23 * 60 + 59 ? 23 * 60 + 59 : end);
}
