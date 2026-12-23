import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/config/supabase_config.dart';
import '../../../../core/providers/dashboard_providers.dart';
import '../../../../core/providers/attendance_type_providers.dart' show attendanceTypesProvider;
import '../../../../core/providers/debug_providers.dart' show effectiveRoleProvider;
import '../../../../core/providers/team_org_providers.dart' show teamOrgEnabledProvider;
import '../../../../core/providers/tenant_providers.dart';
import '../../../../core/utils/dashboard_utils.dart';
import '../../../../data/models/dashboard/dashboard_models.dart' show DashboardSongEntry;
import '../today_layout.dart';

/// "Heute anpassen": the layout of "Heute" of the current group, from the
/// account's `user_metadata['todayCards_<tenantId>']`.
class TodayLayoutNotifier extends Notifier<List<TodayCard>> {
  @override
  List<TodayCard> build() {
    // user_metadata of the signed-in account: rebuild per account and group.
    ref.watch(currentAuthUserIdProvider);
    final tenantId = ref.watch(currentTenantIdProvider);
    if (tenantId == null) return defaultTodayCards();
    Map<String, dynamic>? metadata;
    try {
      metadata = ref.read(supabaseAuthProvider).currentUser?.userMetadata;
    } catch (_) {
      // No Supabase client (yet): the default layout, like
      // currentAuthUserIdProvider.
      metadata = null;
    }
    return mergeTodayCards(metadata?['todayCards_$tenantId']);
  }

  /// Saves [cards] (shown at once, rolled back when the write fails).
  Future<void> setCards(List<TodayCard> cards) async {
    final tenantId = ref.read(currentTenantIdProvider);
    if (tenantId == null) return;
    final previous = state;
    state = cards;
    final optimistic = state;
    try {
      // GoTrue merges `data` into user_metadata: only this key is sent.
      await ref.read(supabaseAuthProvider).updateUser(
            UserAttributes(data: {'todayCards_$tenantId': [for (final c in cards) c.toJson()]}),
          );
    } catch (_) {
      // Only roll back our own change: not after a group or account
      // switch (rebuilt state) or a newer edit.
      if (identical(state, optimistic)) state = previous;
      rethrow;
    }
  }

  Future<void> setVisible(String id, bool visible) => setCards([
        for (final c in state) c.id == id ? c.copyWith(visible: visible) : c,
      ]);

  /// Moves among the parts the current role has (see [reorderTodayCards]).
  Future<void> reorder(int from, int to) {
    if (from == to) return Future.value();
    return setCards(reorderTodayCards(state, ref.read(availableTodayCardsProvider), from, to));
  }

  Future<void> reset() => setCards(defaultTodayCards());
}

final todayLayoutNotifierProvider = NotifierProvider<TodayLayoutNotifier, List<TodayCard>>(
  TodayLayoutNotifier.new,
);

/// The parts of "Heute" the current role can have, in the chosen order.
final availableTodayCardsProvider = Provider<List<TodayCard>>((ref) {
  return availableTodayCards(
    ref.watch(todayLayoutNotifierProvider),
    role: ref.watch(effectiveRoleProvider),
    teamOrgEnabled: ref.watch(teamOrgEnabledProvider),
  );
});

/// The ids of the parts shown on "Heute", in order.
final visibleTodayCardsProvider = Provider<List<String>>((ref) {
  return [
    for (final c in ref.watch(availableTodayCardsProvider))
      if (c.visible) c.id,
  ];
});

/// "Abwesenheiten": absences touching the last 4 weeks and everyone paused.
/// Only loaded while the part is shown.
final todayAbsencesProvider = FutureProvider<List<AbsenceEntry>>((ref) async {
  final repo = ref.watch(dashboardRepositoryWithTenantProvider);
  if (!repo.hasTenantId) return [];
  final (persons, absences) = await (
    ref.watch(dashboardPersonsProvider.future),
    repo.getAbsences(),
  ).wait;
  return DashboardUtils.absences(absences, persons);
});

/// "Neu und ausgetreten": joins and leaves of the last 60 days.
final todayMemberChangesProvider = FutureProvider<List<MemberChange>>((ref) async {
  final persons = await ref.watch(dashboardPersonsProvider.future);
  return DashboardUtils.memberChanges(persons);
});

/// "Aktuelle Werke": every Werk planned from today on, once, soonest Termin
/// first (old dashboard card).
final todayCurrentSongsProvider = FutureProvider<List<DashboardSongEntry>>((ref) async {
  final repo = ref.watch(dashboardRepositoryWithTenantProvider);
  if (!repo.hasTenantId) return [];
  final (rows, types) = await (
    repo.getCurrentSongHistory(),
    ref.watch(attendanceTypesProvider.future),
  ).wait;
  return buildCurrentSongEntries(
    rows,
    typeName: (typeId) {
      final t = types.where((t) => t.id == typeId).firstOrNull;
      return t == null || t.hideName ? null : t.name;
    },
  );
});
