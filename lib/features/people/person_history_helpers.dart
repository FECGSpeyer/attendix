import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/enums.dart';
import '../../core/utils/event_list_utils.dart';
import '../../data/models/person/person.dart';
import '../../l10n/l10n.dart';
import '../../shared/widgets/adaptive/adaptive.dart';

/// Status chip of the "Vergangen" list of the Verlauf page.
enum HistoryFilter { all, excused, late, absent, talks }

/// The chip an entry of `personHistoryProvider` belongs to: "Entschuldigt",
/// "Verspätet" (also "Später (entschuldigt)"), "Abwesend", or "Gespräche"
/// for the "Mit Person gesprochen" entries; null for all others.
HistoryFilter? historyFilterOf(Map<String, dynamic> item) {
  final type = item['type'];
  if (type == PlayerHistoryType.attendance.value) {
    final raw = item['status'];
    final status = AttendanceStatus.fromValue(raw is int ? raw : int.tryParse('${raw ?? ''}') ?? 0);
    return switch (status) {
      AttendanceStatus.excused => HistoryFilter.excused,
      AttendanceStatus.late || AttendanceStatus.lateExcused => HistoryFilter.late,
      AttendanceStatus.absent => HistoryFilter.absent,
      _ => null,
    };
  }
  if (type == PlayerHistoryType.unexcused.value || type == PlayerHistoryType.criticalPerson.value) {
    return HistoryFilter.talks;
  }
  return null;
}

/// [items] that match [filter] ("Alle" keeps all).
List<Map<String, dynamic>> filterHistory(List<Map<String, dynamic>> items, HistoryFilter filter) =>
    filter == HistoryFilter.all ? items : items.where((i) => historyFilterOf(i) == filter).toList();

/// Date of a history entry (local time; null without a readable date),
/// read like [rdGroupEvents] reads it.
DateTime? historyDateOf(Map<String, dynamic> item) => EventListUtils.parse(item['date']?.toString());

/// One season of the Verlauf: from [start] (inclusive) to [end] (exclusive).
@immutable
class HistorySeason {
  const HistorySeason({required this.start, required this.end, required this.items});

  final DateTime start;
  final DateTime end;
  final List<Map<String, dynamic>> items;

  /// "2025/26", or "2025" for a season that starts on 1 January.
  String get years => start.month == 1 && start.day == 1
      ? '${start.year}'
      : '${start.year}/${'${(start.year + 1) % 100}'.padLeft(2, '0')}';
}

/// The calendar day of the tenant's season start, the same everywhere: a
/// plain date ("2026-09-01") is that day; a time with a zone (an older
/// "2026-08-31T22:00:00Z", midnight where the Leitung picked it) is the
/// nearest UTC day, so it stays 1 September in Germany and in Canada alike.
DateTime? seasonStartDay(String? raw) {
  final parsed = DateTime.tryParse(raw ?? '');
  if (parsed == null) return null;
  final day = parsed.isUtc ? parsed.add(const Duration(hours: 12)) : parsed;
  return DateTime(day.year, day.month, day.day);
}

/// Splits the newest-first [history] at the tenant's [seasonStart] (a
/// calendar day, see [seasonStartDay]): the
/// entries of the current season (also those without a date), and the
/// earlier seasons, newest first. The app only knows one season start, so
/// every earlier season is one year, starting on the same day. Without a
/// season start, everything is the current season.
({List<Map<String, dynamic>> current, List<HistorySeason> earlier}) splitHistoryBySeason(
  List<Map<String, dynamic>> history,
  DateTime? seasonStart,
) {
  if (seasonStart == null) return (current: history, earlier: const <HistorySeason>[]);
  final start = DateTime(seasonStart.year, seasonStart.month, seasonStart.day);
  final current = <Map<String, dynamic>>[];
  final bySeason = <int, List<Map<String, dynamic>>>{};
  for (final item in history) {
    final date = historyDateOf(item);
    if (date == null || !date.isBefore(start)) {
      current.add(item);
      continue;
    }
    // Years back from the season start (1 = the season before).
    var back = 1;
    while (date.isBefore(DateTime(start.year - back, start.month, start.day))) {
      back++;
    }
    bySeason.putIfAbsent(back, () => []).add(item);
  }
  final earlier = [
    for (final back in bySeason.keys.toList()..sort())
      HistorySeason(
        start: DateTime(start.year - back, start.month, start.day),
        end: DateTime(start.year - back + 1, start.month, start.day),
        items: bySeason[back]!,
      ),
  ];
  return (current: current, earlier: earlier);
}

/// The person's history as JSON without the entry [item] of
/// `personHistoryProvider` (matched by date, type and text).
List<Map<String, dynamic>> historyWithoutEntry(
  List<PlayerHistoryEntry> history,
  Map<String, dynamic> item,
) {
  final itemDate = item['date']?.toString();
  final itemType = item['type'] as int?;
  final itemText = item['text']?.toString() ?? '';
  return history
      .where((h) => !(h.date == itemDate && h.type == itemType && (h.text ?? '') == itemText))
      .map((h) => h.toJson())
      .toList();
}

/// Ionic onHisItemClicked for NOTES entries.
Future<void> showOldHistoryNote(BuildContext context, DateTime date, String note) {
  return showAppDialog<void>(
    context: context,
    builder: (ctx) => AppAlertDialog(
      title: Text(context.l10n.personNoteChanged),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            DateFormat(dateFmt()).format(date),
            style: Theme.of(ctx).textTheme.titleSmall,
          ),
          const SizedBox(height: AppDimensions.paddingS),
          Text(context.l10n.personOldNote(note)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(context.l10n.commonOk),
        ),
      ],
    ),
  );
}

/// Title of a player history entry (Ionic person.page.html history section).
String historyEntryTitle(int? type, DateTime date) {
  final l10n = l10nWithoutContext;
  final d = DateFormat(dateFmt()).format(date);
  final dt = DateFormat('${dateFmt()} HH:mm').format(date);
  return switch (type) {
    2 || 3 => l10n.personTalkedToAt(dt),
    5 => l10n.personNoteChangedAt(dt),
    1 => l10n.personPausedAt(dt),
    6 => l10n.personActiveSince(dt),
    8 => l10n.personArchivedAt(d),
    9 => l10n.personReactivatedAt(d),
    10 || 11 => l10n.personTransferredAt(d),
    12 || 13 => l10n.personCopiedAt(d),
    7 => d,
    // Ionic: no <h2> for the other types (e.g. 14 genehmigt, 15 abgelehnt).
    _ => '',
  };
}

/// Body text of a player history entry (Ionic getPlayerHistoryTypeText).
String historyEntryBody(int? type, String text) {
  switch (type) {
    case 4:
    case 6:
    case 9:
      return '';
    case 5: // Ionic: <h3>{{ att.text }}</h3> (old note, details on tap)
    case 8:
    case 10:
    case 11:
    case 12:
    case 13:
      return text;
  }
  final l10n = l10nWithoutContext;
  final typeText = switch (type) {
    1 => l10n.commonHistoryPaused,
    2 => l10n.commonHistoryUnexcused,
    3 => '',
    7 => l10n.commonHistoryGroupChange,
    _ => l10n.commonOther,
  };
  final body = text.isNotEmpty ? text : l10n.personNoComment;
  return typeText.isEmpty ? body : '$typeText: $body';
}
