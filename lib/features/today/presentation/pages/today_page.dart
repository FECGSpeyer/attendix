import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/logic/words.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/providers/dashboard_providers.dart';
import '../../../../core/providers/debug_providers.dart';
import '../../../../core/providers/message_providers.dart';
import '../../../../core/providers/holiday_providers.dart' show holidaysProvider;
import '../../../../core/providers/attendance_detail_providers.dart' show attendanceDetailProvider;
import '../../../../core/providers/plan_providers.dart'
    show comingPlanAttendancesProvider, mySharedPlansProvider, orgPlansProvider;
import '../../../../core/providers/song_providers.dart' show currentSongsProvider, songsProvider;
import '../../../attendance/data/providers/event_works_providers.dart' show rdEventWorksProvider;
import '../../../../core/providers/player_providers.dart';
import '../../../../core/providers/realtime_providers.dart';
import '../../../../core/providers/self_service_providers.dart';
import '../../../../core/providers/signout_providers.dart';
import '../../../../core/providers/team_org_providers.dart' show myTasksProvider;
import '../../data/providers/today_providers.dart' show rdSignoutDataProvider;
import '../../data/providers/today_layout_providers.dart' show todayAbsencesProvider, todayCurrentSongsProvider, visibleTodayCardsProvider;
import '../../data/today_layout.dart' show TodayCardIds;
import '../../../../core/theme/design_theme.dart';
import '../../../../l10n/l10n.dart';
import '../../../messages/presentation/widgets/notification_bell.dart';
import '../../../people/data/providers/parents_providers.dart';
import '../../../team_organization/presentation/widgets/my_tasks_card.dart';
import '../../../../shared/widgets/components/group_switch.dart';
import '../../../../shared/widgets/components/desktop.dart';
import '../../../../shared/widgets/components/components.dart';
import '../../../attendance/presentation/widgets/event/event_create_menu.dart' show RdEventCreateMenu;
import '../widgets/applicant_today.dart';
import '../widgets/leader_today.dart';
import '../widgets/parent_today.dart';
import '../widgets/player_today.dart';

/// REDESIGN: "Heute" (canvas D1, S1, R1–R4), the start page of the new
/// design for every role.
///
/// * Dirigent, Verantwortlich, Beobachter: next Termin with the answers,
///   hints that need attention, this week.
/// * Helfer: next Termin with "Anwesenheit erfassen", plus the own Zusage.
/// * Spieler, Stimmführer: own Zusage in one tap, Abmelden with reason in
///   two, the next Termine.
/// * Eltern: next Termine of the children.
/// * Bewerber: waiting page instead of tabs.
class RdTodayPage extends ConsumerWidget {
  const RdTodayPage({super.key});

  Future<void> _refresh(WidgetRef ref, Role role) async {
    ref.invalidate(unreadNotificationCountProvider);
    // "Meine Aufgaben" (all roles except parents, see build).
    if (!role.isParent) ref.invalidate(myTasksProvider);
    if (role.canSeeAttendanceTab) {
      ref.read(attendanceRefetchCounter.notifier).state++;
      ref.invalidate(realtimeAttendanceListProvider);
    }
    if (role.isAdmin || role.isResponsible) {
      ref.invalidate(pendingPlayersProvider);
      ref.invalidate(criticalPlayersProvider);
      ref.invalidate(dashboardPersonsProvider);
      ref.invalidate(todayAbsencesProvider);
      ref.invalidate(todayCurrentSongsProvider);
      ref.invalidate(orgPlansProvider);
      ref.invalidate(mySharedPlansProvider);
      // Desktop: holidays, Werke and the Werke of the next Termin.
      ref.invalidate(holidaysProvider);
      ref.invalidate(songsProvider);
      ref.invalidate(rdEventWorksProvider);
      ref.invalidate(currentSongsProvider);
      ref.invalidate(comingPlanAttendancesProvider);
      ref.invalidate(attendanceDetailProvider);
    }
    if (role.isParent) {
      ref.invalidate(childrenAttendancesProvider);
      return;
    }
    if (!role.isConductor) {
      ref.invalidate(currentSelfServicePlayerProvider);
      ref.invalidate(signoutDataProvider);
      await ref.read(rdSignoutDataProvider.future).catchError((_) => const SignoutData());
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(effectiveRoleProvider);
    final isApplicant = role.isApplicant || ref.watch(isApplicantProvider);
    if (isApplicant) return const RdApplicantToday();

    final firstName = role.isConductor ? null : ref.watch(currentSelfServicePlayerProvider).valueOrNull?.firstName;
    final dateLine = DateFormat.MMMMEEEEd(currentIntlLocale()).format(DateTime.now());

    // Desktop: the leaders' Heute uses the width in two columns; the group
    // already sits at the top of the sidebar.
    final columns = !role.isParent && role.canSeeAttendanceTab && rdTodayColumns(context);
    final sidebar = MediaQuery.sizeOf(context).width >= rdSidebarBreakpoint;
    final showManage = role.isAdmin || role.isResponsible;
    final kind = ref.watch(rdGroupKindProvider);
    // Desktop of Dirigent and Verantwortlich: date, birthdays, "+" and bell
    // in one head; "Meine Aufgaben" sits in the left column.
    final leadDesktop = columns && rdTodayLeadDesktop(context, role);
    return RdPage(
      onRefresh: () => _refresh(ref, role),
      maxWidth: leadDesktop ? 1320 : (columns ? 1240 : 720),
      children: [
        if (leadDesktop) ...[
          _LeadDesktopHead(dateLine: dateLine),
          const SizedBox(height: 16),
          RdLeaderToday(role: role),
        ] else
          ..._standard(
            context,
            ref,
            role,
            sidebar: sidebar,
            showManage: showManage,
            kind: kind,
            firstName: firstName,
            dateLine: dateLine,
          ),
      ],
    );
  }

  List<Widget> _standard(
    BuildContext context,
    WidgetRef ref,
    Role role, {
    required bool sidebar,
    required bool showManage,
    required String kind,
    required String? firstName,
    required String dateLine,
  }) {
    final p = context.rd;
    final l10n = context.l10n;
    return [
      Row(
        children: [
          if (sidebar)
            const Spacer()
          else
            const Flexible(child: Align(alignment: Alignment.centerLeft, child: RdGroupChip())),
          const SizedBox(width: 8),
          if (!sidebar && showManage) ...[
            RdCircleButton(
              key: const Key('rd-today-my-group'),
              icon: Icons.tune,
              label: l10n.rdWordsMyGroup(kind),
              onPressed: () => context.push('${RedesignRoutes.manage}?from=heute'),
            ),
            const SizedBox(width: 8),
          ],
          const _RdBell(),
        ],
      ),
      const SizedBox(height: 18),
      Text(
        firstName != null && firstName.isNotEmpty ? l10n.redesignTodayGreeting(firstName) : dateLine,
        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: p.text2),
      ),
      const SizedBox(height: 2),
      Semantics(header: true, child: Text(l10n.redesignTabToday, style: RdType.largeTitle(p))),
      const SizedBox(height: 18),
      // Open tasks of the Teamorganisation (renders nothing when none). The
      // Leitung places them in "Heute anpassen" (RdLeaderToday).
      if (!role.isParent && !role.canSeeAttendanceTab) const MyTasksCard(),
      if (role.isParent)
        const RdParentToday()
      else if (role.canSeeAttendanceTab)
        RdLeaderToday(role: role)
      else
        RdPlayerToday(role: role),
    ];
  }
}

/// Head of the desktop "Heute" of the Leitung: date with the coming
/// birthdays (they wrap below it when space is short), title, "+" and bell.
class _LeadDesktopHead extends ConsumerWidget {
  const _LeadDesktopHead({required this.dateLine});

  final String dateLine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 14,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(dateLine, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: p.text2)),
                  if (ref.watch(visibleTodayCardsProvider).contains(TodayCardIds.birthdays))
                    const RdTodayBirthdayLinks(),
                ],
              ),
              const SizedBox(height: 2),
              Semantics(header: true, child: Text(l10n.redesignTabToday, style: RdType.largeTitle(p))),
            ],
          ),
        ),
        const SizedBox(width: 12),
        // Termin or, for Teamleitungen, Besprechung (as on "Termine").
        const RdEventCreateMenu(compact: true),
        const SizedBox(width: 8),
        const _RdBell(),
      ],
    );
  }
}

/// Bell with a dot for unread notifications.
class _RdBell extends ConsumerWidget {
  const _RdBell();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(userNotificationsRealtimeProvider);
    final unread = ref.watch(unreadNotificationCountProvider).valueOrNull ?? 0;
    final l10n = context.l10n;
    return RdCircleButton(
      icon: Icons.notifications_outlined,
      label: unread > 0 ? l10n.redesignTodayNotificationsUnread(unread) : l10n.redesignTodayNotifications,
      dot: unread > 0,
      onPressed: () => NotificationBell.open(context, ref),
    );
  }
}
