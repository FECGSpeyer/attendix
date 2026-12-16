import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/attendance_type_providers.dart';
import '../../../../core/providers/debug_providers.dart';
import '../../../../core/providers/realtime_providers.dart';
import '../../../../data/models/attendance/attendance.dart';
import '../../../../l10n/l10n.dart';
import '../../data/providers/events_providers.dart';
import '../../../../shared/widgets/components/split_view.dart';
import '../../../../shared/widgets/components/components.dart';
import '../../../today/presentation/widgets/today_common.dart' show RdInfoCard;
import '../../../organisation/presentation/widgets/org_plans_ui.dart' show RdSplitPlanDetail;
import 'event_page.dart';
import 'events_page.dart';

/// REDESIGN: "Termine" on wide screens (canvas "Beta: Desktop-UX", A).
///
/// Until a Termin is chosen on the left, the next upcoming Termin is open on
/// the right. In the segment "Ablaufpläne" (`?tab=plans`) the right column
/// shows the chosen, at first the next upcoming Ablaufplan instead
/// ([RdSplitPlanDetail]), never a Termin from "Kommend". Roles that do not
/// open the Termin page from the list (Mitglieder, Eltern) keep the list alone.
class RdEventsSplitHome extends ConsumerWidget {
  const RdEventsSplitHome({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(effectiveRoleProvider);
    if (role.isParent || !role.canSeeAttendanceTab || !role.canAddAttendance) {
      return const RdEventsPage();
    }
    final l10n = context.l10n;
    final tab = GoRouter.maybeOf(context) != null ? GoRouterState.of(context).uri.queryParameters['tab'] : null;
    // Same condition as the segment itself (`RdEventsPage._leaderBody`).
    final plansTab = (tab == 'plans' || tab == 'org') && (role.isAdmin || role.isResponsible);
    if (plansTab) {
      return RdSplitView(
        list: const RdEventsPage(),
        detail: const RdSplitPlanDetail(),
        selectedId: null,
        emptyText: l10n.redesignSplitPlansEmpty,
        emptyIcon: Icons.event_note_outlined,
      );
    }
    final async = ref.watch(realtimeAttendanceListProvider);
    final all = async.valueOrNull;
    final types = ref.watch(attendanceTypesProvider).valueOrNull ?? const <AttendanceType>[];
    final next = all == null ? null : rdUpcoming(all, types: types).where((a) => a.id != null).firstOrNull?.id;
    return RdSplitView(
      list: const RdEventsPage(),
      detail: next == null ? null : RdEventPage(key: ValueKey('rd-event-$next'), attendanceId: next),
      selectedId: next,
      emptyText: l10n.redesignSplitEventsEmpty,
      empty: RdPage(
        children: [
          if (all != null)
            RdInfoCard(text: l10n.redesignTodayNoUpcoming, icon: Icons.event_available_outlined)
          else if (async.hasError && !async.isLoading)
            RdInfoCard(
              text: l10n.redesignTodayLoadFailed,
              icon: Icons.cloud_off_outlined,
              action: RdOutlineButton(
                label: l10n.redesignCommonRetry,
                onPressed: () => ref.invalidate(realtimeAttendanceListProvider),
              ),
            )
          else
            RdInfoCard(text: l10n.redesignTodayLoading, loading: true),
        ],
      ),
    );
  }
}
