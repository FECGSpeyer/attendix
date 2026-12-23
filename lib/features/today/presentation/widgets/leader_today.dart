import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/logic/dates.dart' show rdDaysBetween;
import '../../../../core/providers/attendance_type_providers.dart';
import '../../../../core/providers/attendance_providers.dart' show attendanceRepositoryWithTenantProvider;
import '../../../../core/providers/dashboard_providers.dart';
import '../../../../core/providers/holiday_providers.dart' show holidaysProvider;
import '../../../../core/providers/organisation_providers.dart' show currentOrganisationProvider;
import '../../../../core/providers/player_providers.dart';
import '../../../../core/providers/realtime_providers.dart';
import '../../../../core/providers/role_permission_providers.dart';
import '../../../../core/providers/song_providers.dart' show songsProvider;
import '../../../../core/providers/tenant_providers.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_palette.dart' show RdPalette;
import '../../../../core/theme/design_theme.dart';
import '../../../../core/services/holiday_service.dart' show Holiday;
import '../../../../core/utils/dashboard_utils.dart' show BirthdayEntry;
import '../../../../core/utils/toast_helper.dart' show ToastAction, ToastHelper;
import '../../../../core/utils/event_list_utils.dart';
import '../../../../data/models/attendance/attendance.dart';
import '../../../../data/models/person/person.dart';
import '../../../../data/repositories/attendance_repository.dart' show AttendanceRepository;
import '../../../../data/models/song/song.dart' show Song, SongExtension;
import '../../../../data/repositories/sign_in_out_repository.dart' show CrossTenantPersonAttendance;
import '../../../../l10n/l10n.dart';
import '../../../attendance/data/providers/events_providers.dart' show rdAttendanceDurationDays, rdSortStartOf, rdUnrecordedProvider, rdUpcomingCountsProvider;
import '../../data/providers/today_providers.dart';
import '../../data/today_todo.dart';
import '../../../attendance/data/providers/event_works_providers.dart' show rdEventWorksProvider;
import '../../../attendance/presentation/widgets/event/event_now.dart' show RdPlanTimeline, rdPlanOf;
import '../../../attendance/presentation/widgets/event/event_sections.dart' show rdChecklistWriter, rdShowsProgram;
import '../../../planning/presentation/attendance_plan_viewer.dart' show openAttendancePlanViewer;
import '../../../team_organization/presentation/widgets/my_tasks_card.dart' show MyTasksCard;
import '../../../attendance/data/event_details_logic.dart';
import '../../../attendance/data/event_phase.dart' show rdEventSpan;
import '../../../organisation/presentation/widgets/org_plans_ui.dart' show RdTodayOrgPlansCard;
import '../../../settings/presentation/widgets/manage/manage_list.dart' show rdLoadedValue;
import '../../../../shared/widgets/components/desktop.dart';
import '../../../../shared/widgets/components/components.dart';
import '../../data/providers/today_layout_providers.dart' show visibleTodayCardsProvider;
import '../../data/today_layout.dart' show TodayCardIds;
import 'player_today.dart';
import 'today_cards.dart';
import 'remind_open_sheet.dart';
import 'today_common.dart';
import 'duty_section.dart';

part 'leader_today_desktop.dart';

/// REDESIGN: "Heute" of Dirigent, Verantwortlich, Beobachter and Helfer
/// (canvas D1, R3): next Termin with its answers, what needs attention,
/// upcoming birthdays.
class RdLeaderToday extends ConsumerWidget {
  const RdLeaderToday({super.key, required this.role});

  final Role role;

  /// Upcoming Termine (not ended), soonest first, without the type filter
  /// of the Termin list.
  static List<Attendance> upcomingOf(List<Attendance> all,
      {DateTime? now, List<AttendanceType> types = const []}) {
    final current = now ?? DateTime.now();
    final upcoming = all
        .where((a) => !EventListUtils.hasEnded(a.date, rdAttendanceDurationDays(a, types), now: current))
        .toList();
    DateTime keyOf(Attendance a) => rdSortStartOf(a, types) ?? DateTime(9999);
    upcoming.sort((a, b) => keyOf(a).compareTo(keyOf(b)));
    return upcoming;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final listAsync = ref.watch(realtimeAttendanceListProvider);
    final isLead = role.isAdmin || role.isResponsible;

    final all = listAsync.valueOrNull;
    if (all == null) {
      if (listAsync.hasError) {
        return RdInfoCard(
          text: l10n.redesignTodayLoadFailed,
          icon: Icons.error_outline,
          action: RdOutlineButton(
            label: l10n.redesignCommonRetry,
            onPressed: () => ref.read(attendanceRefetchCounter.notifier).state++,
          ),
        );
      }
      return RdInfoCard(text: l10n.redesignTodayLoading, loading: true);
    }

    final types = ref.watch(attendanceTypesProvider).valueOrNull ?? const <AttendanceType>[];
    final upcoming = upcomingOf(all, types: types);
    final next = upcoming.firstOrNull;
    // Who helps and plays: the own answer for the next Termin is a line of
    // its card, not a second card with the same head. Only when that Termin
    // is also the one "Deine Zusage" would show.
    final ownAsync = role.canSeeSelfServiceTab ? ref.watch(rdSignoutDataProvider) : null;
    final ownData = ownAsync?.valueOrNull;
    // Until the own Termine are there nobody knows which of the two it
    // will be: no card that disappears again.
    final ownPending =
        next != null && role.canAddAttendance && ownAsync != null && ownData == null && !ownAsync.hasError;
    final ownFocus = ownData == null ? null : rdTodayFocus(ownData);
    final ownNext =
        next != null &&
                role.canAddAttendance &&
                ownFocus != null &&
                ownFocus.isMember &&
                ownFocus.id != null &&
                !ownFocus.isDutyRequested &&
                ownFocus.attendanceId == next.id &&
                ownFocus.tenantId == next.tenantId
            ? ownFocus
            : null;

    final visible = ref.watch(visibleTodayCardsProvider);
    final nextCard = <Widget>[
      // UX V1: Beobachter cannot open Termine (Ionic); say so once
      // instead of rows that look tappable.
      if (role.isViewer) ...[
        RdInfoCard(text: l10n.redesignTodayViewerHint, icon: Icons.info_outline),
        const SizedBox(height: 16),
      ],
      if (next == null)
        RdInfoCard(
          text: l10n.redesignTodayNoUpcoming,
          icon: Icons.event_available_outlined,
          action: RdOutlineButton(
            label: l10n.redesignTodayAllEvents,
            onPressed: () => context.go(RedesignRoutes.events),
          ),
        )
      else
        _NextEventCard(attendance: next, canOpen: role.canAddAttendance, canRemind: isLead, own: ownNext),
      if (isLead) const RdTodayOrgPlansCard(),
    ];
    final own = <Widget>[
      if (role.canSeeSelfServiceTab) ...[
        // The own answer for the Termin above sits in its card ("Du").
        if (ownNext == null && !ownPending) ...[
          const SizedBox(height: 24),
          const RdOwnAnswerSection(),
        ],
        const RdDutySection(),
      ],
    ];

    // Desktop of Dirigent and Verantwortlich: what is to do and the next
    // Termine on the left, the next Termin with Ablauf and Werke on the
    // right (see leader_today_desktop.dart).
    if (rdTodayLeadDesktop(context, role)) {
      return _LeadDesktop(upcoming: upcoming, types: types, visible: visible);
    }

    // The parts chosen in "Heute anpassen", in their order (like the cards
    // of the old dashboard). Each brings its own space above it, only when
    // it shows something, so a part without content leaves no gap.
    Widget? part(String id, double top) => switch (id) {
          TodayCardIds.nextEvent => Padding(
              padding: EdgeInsets.only(top: top),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: nextCard),
            ),
          TodayCardIds.attention => isLead ? _AttentionSection(next: next, padding: EdgeInsets.only(top: top)) : null,
          TodayCardIds.myTasks => MyTasksCard(padding: EdgeInsets.only(top: top)),
          TodayCardIds.nextPlan => next == null ? null : _NextPlanSection(attendance: next, top: top),
          TodayCardIds.nextWorks => next == null ? null : _NextWorksSection(attendance: next, top: top),
          TodayCardIds.birthdays => switch (isLead ? _birthdayLine(context, ref) : null) {
              final line? => Padding(
                  padding: EdgeInsets.only(top: top),
                  child: RdInfoCard(text: line, icon: Icons.cake_outlined),
                ),
              null => null,
            },
          TodayCardIds.currentSongs => RdTodayCurrentSongsSection(top: top),
          TodayCardIds.absences => RdTodayAbsencesSection(top: top),
          TodayCardIds.memberChanges => RdTodayMemberChangesSection(top: top),
          _ => null,
        };
    final parts = <Widget>[
      for (final (i, id) in visible.indexed)
        if (part(id, i == 0 ? 0 : 24) case final w?) w,
    ];
    final footer = <Widget>[
      if (visible.isEmpty) const RdTodayAllHidden(),
      const RdTodayCustomizeLink(),
    ];

    // Desktop of Helfer and Beobachter: the chosen parts on the left, their
    // own answer below.
    if (rdTodayColumns(context)) {
      return RdDesktopColumns(
        minWidth: 0,
        left: [...parts, ...own, ...footer],
        right: const [],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [...parts, ...own, ...footer],
    );
  }

  /// "Geburtstag: Lea (morgen)" or "Geburtstage: Lea (morgen), Jonas (Sa 14.11.)" for
  /// the coming 7 days.
  String? _birthdayLine(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final soon = rdSoonBirthdays(ref.watch(dashboardBirthdaysProvider).valueOrNull ?? const []);
    if (soon.isEmpty) return null;
    String day(BirthdayEntry b) => rdBirthdayDay(l10n, b);
    if (soon.length == 1) return l10n.redesignTodayBirthday(soon.first.person.firstName, day(soon.first));
    return l10n.redesignTodayBirthdays(
      soon.map((b) => '${b.person.firstName} (${day(b)})').join(', '),
    );
  }

}

class _NextEventCard extends ConsumerWidget {
  const _NextEventCard({
    required this.attendance,
    required this.canOpen,
    this.canRemind = false,
    this.own,
    this.desktop = false,
  });

  /// Desktop of the Leitung: the section above names it "Nächster Termin",
  /// the whole card opens the Termin, the sign-outs have their "Gründe" and
  /// "Anwesenheit erfassen" is the main button only on the day itself.
  final bool desktop;

  /// The viewer's own entry for this Termin (helpers and leads who play):
  /// shown as the line "Du" instead of a second card.
  final CrossTenantPersonAttendance? own;

  final Attendance attendance;

  /// Dirigent and Verantwortlich: "6 offen" opens the reminder (UX D2).
  final bool canRemind;

  /// Beobachter only see the list, not the Termin (route guard).
  final bool canOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final type = ref.watch(rdAttendanceTypeProvider(attendance.typeId));
    final info = rdEventInfo(attendance, type);
    final id = attendance.id;
    final countsAsync = id == null ? null : ref.watch(rdAttendanceCountsProvider(id));
    final counts = countsAsync?.valueOrNull;
    final countsFailed = countsAsync != null && countsAsync.hasError && !countsAsync.isLoading;
    // The link counts exactly whom the remind sheet asks (duty Termine skip
    // stand-ins, a Helfer only the own group), not every open answer.
    // Until the list is there (or when it failed) the open answers count.
    final open = counts?.open ?? 0;
    final toRemind = canRemind && id != null && open > 0
        ? ref.watch(rdOpenPersonsProvider(id)).valueOrNull?.length ?? open
        : 0;
    final hasTime = (attendance.startTime ?? type?.startTime)?.isNotEmpty ?? false;
    final countdown = rdCountdown(l10n, info.start, hasTime: hasTime);
    final meta = [info.timeRange, info.place].where((s) => s.isNotEmpty).join(' · ');
    final orgName = attendance.isOrgPlan
        ? ref.watch(currentOrganisationProvider).valueOrNull?.name
        : null;

    final openEvent = canOpen && id != null ? () => context.push(RedesignRoutes.event(id)) : null;
    final excused = counts?.excused ?? 0;
    final deadline = desktop && (counts?.open ?? 0) > 0 ? rdOpenDeadline(attendance.deadline) : null;
    final today = _startedOrToday(info.start);
    final remindLink = toRemind > 0 && counts != null
        ? InkWell(
            key: const Key('rd-today-remind'),
            borderRadius: BorderRadius.circular(8),
            onTap: () => showRdRemindOpenSheet(
              context,
              attendanceId: id!,
              title: info.title,
              when: rdRemindWhen(info.start, hasTime: hasTime),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    toRemind == counts.open ? l10n.redesignCountersRemind : l10n.redesignRemindSomeLink(toRemind),
                    style: _linkStyle(p),
                  ),
                  Icon(Icons.chevron_right, size: 16, color: p.link),
                ],
              ),
            ),
          )
        : null;
    // Desktop: the reasons of the sign-outs open from the counts (the
    // phone has its own row "Abmeldungen" for them).
    final reasonsLink = desktop && excused > 0 && openEvent != null
        ? InkWell(
            key: const Key('rd-today-reasons'),
            borderRadius: BorderRadius.circular(8),
            onTap: openEvent,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l10n.redesignTodayReasons, style: _linkStyle(p)),
                  Icon(Icons.chevron_right, size: 16, color: p.link),
                ],
              ),
            ),
          )
        : null;
    final links = [if (remindLink != null) remindLink, if (reasonsLink != null) reasonsLink];

    return RdCard(
      key: const Key('rd-today-next'),
      onTap: desktop ? openEvent : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: RdEyebrow(
                  desktop
                      ? (info.start == null ? '' : rdRelativeDay(l10n, info.start!))
                      : '${l10n.redesignTodayNextEvent} · '
                          '${info.start == null ? '' : rdRelativeDay(l10n, info.start!)}',
                ),
              ),
              if (attendance.isOrgPlan) ...[
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 150),
                  child: RdOrgPill(
                    orgName != null && orgName.isNotEmpty ? orgName : l10n.rdOrgBadge,
                    compact: true,
                  ),
                ),
                if (countdown != null) const SizedBox(width: 6),
              ],
              if (countdown != null) RdPill(countdown, tone: RdTone.primary),
              if (desktop && openEvent != null) ...[
                const SizedBox(width: 4),
                Icon(Icons.chevron_right, size: 20, color: p.text2),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Semantics(header: true, child: Text(info.title, style: RdType.cardTitle(p))),
          if (meta.isNotEmpty) ...[const SizedBox(height: 4), Text(meta, style: RdType.meta(p, size: 15))],
          const SizedBox(height: 16),
          // The counts arrive after the card: the row keeps its height
          // meanwhile, so nothing below moves under the finger.
          if (id != null) ...[
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: counts == null
                    ? Text(countsFailed ? '' : l10n.redesignTodayLoading, style: RdType.meta(p, size: 13))
                    : counts.total == 0
                    ? Text(l10n.attendanceNoPeople, style: RdType.meta(p, size: 13))
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RdStatusCounters(
                            counters: rdAnswerCounters(context, counts),
                            semanticLabel: _countsLine(l10n, counts),
                            // "offen" always counts the open answers; when
                            // fewer are reminded (stand-ins, another group)
                            // the link says how many.
                            // Desktop: the links get their own line below
                            // the numbers (the column is narrow).
                            trailing: desktop || links.isEmpty ? null : links.first,
                          ),
                          if (desktop && links.isNotEmpty) Wrap(spacing: 16, children: links),
                          if (counts.open == 0 && rdEventExpectsAnswers(type)) ...[
                            const SizedBox(height: 8),
                            Text(l10n.redesignTodayAnswered, style: RdType.meta(p, size: 13)),
                          ],
                          if (deadline != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              l10n.redesignTodayDeadline(rdDeadlineLabel(deadline)),
                              style: RdType.meta(p, size: 13),
                            ),
                          ],
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (own != null) ...[RdOwnAnswerRow(attendance: own!), const SizedBox(height: 12)],
          if (id != null && canOpen)
            SizedBox(
              width: double.infinity,
              // Desktop: before the day it is no longer the main button
              // (the one of "Zu erledigen" or none).
              child: desktop && !today
                  ? RdOutlineButton(
                      label: l10n.redesignTodayRecord,
                      icon: Icons.checklist_rounded,
                      onPressed: () => context.push(RedesignRoutes.event(id, record: true)),
                    )
                  : RdPrimaryButton(
                      label: l10n.redesignTodayRecord,
                      icon: Icons.checklist_rounded,
                      wrapLabel: desktop,
                      onPressed: () => context.push(RedesignRoutes.event(id, record: true)),
                    ),
            ),
        ],
      ),
    );
  }

  static TextStyle _linkStyle(RdPalette p) => TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: p.link,
        decoration: TextDecoration.underline,
        decorationColor: p.link,
      );

  static String _countsLine(AppLocalizations l10n, RdStatusCounts c) => [
    l10n.redesignTodayCountYes(c.present),
    if (c.excused > 0) l10n.redesignTodayCountExcused(c.excused),
    if (c.lateAnnounced > 0) l10n.redesignTodayCountLater(c.lateAnnounced),
    if (c.absent > 0) l10n.redesignTodayCountAbsent(c.absent),
    if (c.open > 0) l10n.redesignTodayCountOpen(c.open),
  ].join(' · ');
}

/// "Braucht deine Aufmerksamkeit" (Dirigent, Verantwortlich): new
/// registrations, critical members, sign-outs for the next Termin.
class _AttentionSection extends ConsumerWidget {
  const _AttentionSection({required this.next, this.padding = const EdgeInsets.only(top: 24)});

  /// Space around the section (below it when it opens a desktop column).
  final EdgeInsets padding;

  final Attendance? next;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final pending = ref.watch(pendingPlayersProvider).valueOrNull?.length ?? 0;
    // Same set as the Problemfälle filter of Mitglieder: active only. Only
    // loaded people of this group: no names from before a group switch.
    final tenantId = ref.watch(currentTenantProvider)?.id;
    final criticalPeople =
        rdLoadedValue(ref.watch(criticalPlayersProvider))?.where((x) => !x.paused && x.tenantId == tenantId).toList() ??
        const <Person>[];
    final critical = criticalPeople.length;
    final nextId = next?.id;
    final unrecorded = ref.watch(rdUnrecordedProvider).valueOrNull ?? const <int>[];
    final excused = nextId == null
        ? 0
        : ref.watch(rdAttendanceCountsProvider(nextId)).valueOrNull?.excused ?? 0;
    // Vorbereitung tasks due within a day or overdue (Termine still ahead).
    final types = ref.watch(attendanceTypesProvider).valueOrNull ?? const <AttendanceType>[];
    final prep = ref.watch(canViewAttendanceChecklistProvider)
        ? rdDuePrepTasks(
            (ref.watch(realtimeAttendanceListProvider).valueOrNull ?? const <Attendance>[]).where(
              (a) => a.id != null && !a.archived && !_eventOver(a, types),
            ),
          )
        : const <({Attendance attendance, ChecklistItem item})>[];
    final prepOverdue = prep.any((t) => rdChecklistDue(t.item) == RdDue.overdue);

    final rows = <Widget>[
      if (pending > 0)
        RdListRow(
          leading: RdRowIcon(Icons.person_add_alt_1_outlined, color: p.primary, background: p.soft),
          title: l10n.redesignTodayPending(pending),
          subtitle: l10n.redesignTodayPendingHint,
          trailing: RdCountBadge(pending),
          onTap: () => context.push(RedesignRoutes.approvalsFrom('heute')),
        ),
      if (critical > 0)
        RdListRow(
          leading: RdRowIcon(Icons.warning_amber_rounded, color: p.absent, background: p.absentSoft),
          title: l10n.redesignTodayCritical(critical),
          subtitle: _criticalNames(l10n, criticalPeople),
          trailing: RdCountBadge(critical, tone: RdTone.absent),
          // The Problemfälle as a pushed list: back returns to "Heute".
          onTap: () => context.push(RedesignRoutes.criticalMembers(from: 'heute')),
        ),
      if (unrecorded.isNotEmpty)
        RdListRow(
          leading: RdRowIcon(Icons.edit_note_rounded, color: p.late, background: p.lateSoft),
          title: l10n.redesignTodayUnrecorded(unrecorded.length),
          subtitle: _unrecordedLine(ref, unrecorded),
          trailing: RdCountBadge(unrecorded.length, tone: RdTone.late),
          // Newest first: the one most likely still to be recorded.
          onTap: () => context.push(RedesignRoutes.event(unrecorded.last, record: true)),
        ),
      if (prep.isNotEmpty)
        RdListRow(
          key: const Key('rd-today-prep'),
          leading: RdRowIcon(
            Icons.task_alt_rounded,
            color: prepOverdue ? p.absent : p.late,
            background: prepOverdue ? p.absentSoft : p.lateSoft,
          ),
          title: l10n.redesignTodayPrepDue(prep.length),
          subtitle: _prepLine(ref, prep.first),
          trailing: RdCountBadge(prep.length, tone: prepOverdue ? RdTone.absent : RdTone.late),
          // The most urgent one: its Termin shows the Vorbereitung in the Überblick.
          onTap: () => context.push(RedesignRoutes.event(prep.first.attendance.id!)),
        ),
      if (excused > 0 && nextId != null)
        RdListRow(
          leading: RdRowIcon(Icons.event_busy_outlined, color: p.excused, background: p.excusedSoft),
          title: l10n.redesignTodaySignouts(excused),
          subtitle: l10n.redesignTodaySignoutsHint,
          trailing: RdCountBadge(excused, tone: RdTone.excused),
          onTap: () => context.push(RedesignRoutes.event(nextId)),
        ),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RdSectionHeader(l10n.redesignTodayAttention),
          RdGroupedList(children: rows),
        ],
      ),
    );
  }
}

/// Whether the Termin [a] is over, with its end time (or its type's).
bool _eventOver(Attendance a, List<AttendanceType> types, {DateTime? now}) {
  final type = types.where((t) => t.id == a.typeId).firstOrNull;
  final span = rdEventSpan(
    day: EventListUtils.parse(a.date),
    startTime: a.startTime ?? type?.startTime,
    endTime: a.endTime ?? type?.endTime,
    durationDays: rdAttendanceDurationDays(a, types),
  );
  if (span == null) return EventListUtils.hasEnded(a.date, rdAttendanceDurationDays(a, types), now: now);
  return !(now ?? DateTime.now()).isBefore(span.end);
}

/// "Raum aufschließen · Probe 17.11." for the most urgent Vorbereitung task.
String _prepLine(WidgetRef ref, ({Attendance attendance, ChecklistItem item}) task) {
  final a = task.attendance;
  return [
    task.item.text,
    [
      rdEventInfo(a, ref.watch(rdAttendanceTypeProvider(a.typeId))).title,
      if (EventListUtils.parse(a.date) case final d?) '${d.day}.${d.month}.',
    ].join(' '),
  ].join(' · ');
}

/// "Probe 29.10., Probe 22.10." for the not yet recorded Termine (newest
/// first, at most three).
String _unrecordedLine(WidgetRef ref, List<int> ids) {
  final all = ref.watch(realtimeAttendanceListProvider).valueOrNull ?? const <Attendance>[];
  final byId = {for (final a in all) a.id: a};
  return [
    for (final id in ids.reversed.take(3))
      if (byId[id] case final a?)
        [
          rdEventInfo(a, ref.watch(rdAttendanceTypeProvider(a.typeId))).title,
          if (EventListUtils.parse(a.date) case final d?) '${d.day}.${d.month}.',
        ].join(' '),
  ].join(', ');
}

/// "Anna Becker, Jonas Klein und 2 weitere" (the Problemfälle on Heute).
String _criticalNames(AppLocalizations l10n, List<Person> people, {int shown = 2}) {
  final names = [for (final x in people.take(shown)) '${x.firstName} ${x.lastName}'.trim()].join(', ');
  return people.length > shown ? l10n.rdCriticalNames(names, people.length - shown) : names;
}
