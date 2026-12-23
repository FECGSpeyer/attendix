import 'package:flutter/foundation.dart';

import '../../../core/constants/enums.dart';

/// The parts of "Heute" of the Leitung that each person can show, hide and
/// order ("Heute anpassen"), like the cards of the old dashboard.
///
/// Wire values are stored per group in Supabase
/// `user_metadata['todayCards_<tenantId>']` as `[{id, visible}, …]`, so the
/// choice follows the account to every device. The key is separate from the
/// old dashboard's `dashboardCards_<tenantId>`: its cards were different.
abstract class TodayCardIds {
  /// The next Termin with its answers (and the Ablaufpläne of today).
  static const String nextEvent = 'next-event';

  /// "Braucht deine Aufmerksamkeit" (phone) or "Zu erledigen" (computer).
  static const String attention = 'attention';

  /// "Meine Aufgaben" of the Teamorganisation.
  static const String myTasks = 'my-tasks';

  /// Birthdays of the coming 7 days.
  static const String birthdays = 'birthdays';

  /// The Ablauf of the next Termin.
  static const String nextPlan = 'next-plan';

  /// The Werke of the next Termin.
  static const String nextWorks = 'next-works';

  /// Werke planned from today on (old dashboard card "Aktuelle Werke").
  static const String currentSongs = 'current-songs';

  /// Absences and pauses (old dashboard card "Abwesenheiten").
  static const String absences = 'absences';

  /// Joins and leaves of the last 60 days (old dashboard card).
  static const String memberChanges = 'member-changes';

  /// Default order (the "Heute" before it could be changed, plus the
  /// Ablauf and Werke the computer already showed).
  static const List<String> all = [
    myTasks,
    nextEvent,
    attention,
    nextPlan,
    nextWorks,
    currentSongs,
    birthdays,
    absences,
    memberChanges,
  ];

  /// Off until switched on: they were cards of the old dashboard, the new
  /// "Heute" stays short unless someone wants more.
  static const Set<String> hiddenByDefault = {absences, memberChanges};
}

/// Visibility and position of one part of "Heute".
@immutable
class TodayCard {
  const TodayCard(this.id, {this.visible = true});

  final String id;
  final bool visible;

  TodayCard copyWith({bool? visible}) => TodayCard(id, visible: visible ?? this.visible);

  Map<String, Object> toJson() => {'id': id, 'visible': visible};

  @override
  bool operator ==(Object other) => other is TodayCard && other.id == id && other.visible == visible;

  @override
  int get hashCode => Object.hash(id, visible);

  @override
  String toString() => 'TodayCard($id, visible: $visible)';
}

/// Default layout: today's "Heute" plus the old cards switched off.
List<TodayCard> defaultTodayCards() => [
      for (final id in TodayCardIds.all)
        TodayCard(id, visible: !TodayCardIds.hiddenByDefault.contains(id)),
    ];

/// The stored layout: keeps its order, appends parts added later (with
/// their default) and drops unknown or doubled ids.
List<TodayCard> mergeTodayCards(Object? stored) {
  if (stored is! List) return defaultTodayCards();
  final seen = <String>{};
  final cards = <TodayCard>[];
  for (final raw in stored) {
    if (raw is! Map) continue;
    final id = raw['id'];
    if (id is! String || !TodayCardIds.all.contains(id) || !seen.add(id)) continue;
    cards.add(TodayCard(id, visible: raw['visible'] != false));
  }
  if (cards.isEmpty) return defaultTodayCards();
  return [
    ...cards,
    for (final d in defaultTodayCards())
      if (!seen.contains(d.id)) d,
  ];
}

/// The parts [role] can have on "Heute": what needs attention, birthdays,
/// absences and member changes only for Dirigent and Verantwortlich,
/// "Meine Aufgaben" only with Teamorganisation.
List<TodayCard> availableTodayCards(
  List<TodayCard> cards, {
  required Role role,
  required bool teamOrgEnabled,
}) {
  final lead = role.isAdmin || role.isResponsible;
  return cards.where((c) {
    switch (c.id) {
      case TodayCardIds.attention:
      case TodayCardIds.birthdays:
      case TodayCardIds.absences:
      case TodayCardIds.memberChanges:
        return lead;
      case TodayCardIds.myTasks:
        return teamOrgEnabled;
      default:
        return true;
    }
  }).toList();
}

/// Moves the part at [from] to [to] among the [available] parts ([to] is
/// the index after taking the part out, as `onReorderItem` reports it).
/// Parts the role does not have keep their place at the end.
List<TodayCard> reorderTodayCards(List<TodayCard> cards, List<TodayCard> available, int from, int to) {
  if (from < 0 || from >= available.length) return cards;
  final shown = [...available];
  final ids = {for (final c in shown) c.id};
  final rest = cards.where((c) => !ids.contains(c.id)).toList();
  final moved = shown.removeAt(from);
  shown.insert(to.clamp(0, shown.length), moved);
  return [...shown, ...rest];
}
