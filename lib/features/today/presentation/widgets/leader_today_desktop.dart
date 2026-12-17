part of 'leader_today.dart';

/// Desktop "Heute" of Dirigent and Verantwortlich (two columns): what is to
/// do and the next Termine on the left, the next Termin with its Ablauf and
/// Werke on the right (canvas "Heute Desktop v2").
bool rdTodayLeadDesktop(BuildContext context, Role role) =>
    (role.isAdmin || role.isResponsible) && rdTodayColumns(context);

/// Height of the section titles of both columns, so the cards start level.
const double _titleHeight = 40;

class _LeadDesktop extends ConsumerWidget {
  const _LeadDesktop({required this.upcoming, required this.types});

  final List<Attendance> upcoming;
  final List<AttendanceType> types;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final next = upcoming.firstOrNull;
    return RdDesktopColumns(
      minWidth: 0,
      left: [
        _TodoSection(upcoming: upcoming, types: types),
        // "Meine Aufgaben" of the Teamorganisation (nothing when none).
        const MyTasksCard(),
        _UpcomingSection(upcoming: upcoming, types: types),
      ],
      right: [
        // Free and Org-Ablaufpläne of today (only on such a day).
        const RdTodayOrgPlansCard(),
        _SectionTitle(l10n.redesignTodayNextEvent),
        if (next == null)
          RdInfoCard(text: l10n.redesignTodayNoUpcoming, icon: Icons.event_available_outlined)
        else ...[
          _NextEventCard(attendance: next, canOpen: true, canRemind: true, desktop: true),
          _NextPlanSection(attendance: next),
          _NextWorksSection(attendance: next),
        ],
      ],
    );
  }
}

/// Section title with an optional count and link, [_titleHeight] high.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.count, this.link, this.onLink});

  final String title;
  final int? count;
  final String? link;
  final VoidCallback? onLink;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _titleHeight),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(child: Semantics(header: true, child: Text(title, style: RdType.section(p)))),
                  if (count != null && count! > 0) ...[const SizedBox(width: 8), RdCountBadge(count!)],
                ],
              ),
            ),
            if (link != null && onLink != null) RdTextLink(label: link!, onTap: onLink!),
          ],
        ),
      ),
    );
  }
}

/// One row of "Zu erledigen": a direct action as a compact button, or a
/// count and a chevron for rows that only lead somewhere.
class _TodoRow extends StatelessWidget {
  const _TodoRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.pill,
    this.action,
    this.onAction,
    this.primary = false,
    this.badge,
    this.onTap,
  });

  final RdRowIcon icon;
  final String title;
  final String? subtitle;
  final RdPill? pill;
  final String? action;
  final VoidCallback? onAction;
  final bool primary;
  final RdCountBadge? badge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    // Large text: the button goes below the text instead of beside it.
    final stacked = MediaQuery.textScalerOf(context).scale(16) > 20;
    final button = action == null
        ? null
        : primary
            ? RdPrimaryButton(label: action!, onPressed: onAction, height: 40, wrapLabel: true)
            : RdOutlineButton(label: action!, onPressed: onAction, height: 40);
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: p.text)),
        if (subtitle != null && subtitle!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(subtitle!, style: RdType.meta(p, size: 13)),
          ),
        if (pill != null) Padding(padding: const EdgeInsets.only(top: 6), child: pill!),
        if (stacked && button != null) Padding(padding: const EdgeInsets.only(top: 8), child: button),
      ],
    );
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap ?? onAction,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                icon,
                const SizedBox(width: 12),
                Expanded(child: text),
                if (!stacked && button != null) ...[const SizedBox(width: 12), button],
                if (button == null) ...[
                  if (badge != null) ...[const SizedBox(width: 8), badge!],
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right, size: 20, color: p.text2),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Zu erledigen": not yet recorded Termine, open answers shortly before
/// their deadline, due Vorbereitung, new registrations and Problemfälle.
/// Only what disappears once it is done; the sign-outs of the next Termin
/// stand in its card ("Gründe").
class _TodoSection extends ConsumerStatefulWidget {
  const _TodoSection({required this.upcoming, required this.types});

  final List<Attendance> upcoming;
  final List<AttendanceType> types;

  @override
  ConsumerState<_TodoSection> createState() => _TodoSectionState();
}

class _TodoSectionState extends ConsumerState<_TodoSection> {
  /// Tasks ticked here, hidden until the list has them as done.
  final _checked = <String>{};

  static const _maxPrepRows = 3;
  static const _maxRemindRows = 2;

  Future<void> _check(Attendance attendance, ChecklistItem item, {bool done = true}) async {
    final id = attendance.id;
    if (id == null) return;
    final l10n = context.l10n;
    final key = '$id/${item.id}';
    setState(() => done ? _checked.add(key) : _checked.remove(key));
    final write = rdChecklistWriter(context, ref, id);
    // The list as stored now, so a change made elsewhere is kept.
    Attendance? fresh;
    try {
      fresh = await ref.read(attendanceDetailProvider(id).future);
    } catch (_) {
      fresh = null;
    }
    final items = fresh?.checklist ?? attendance.checklist ?? const <ChecklistItem>[];
    final ok = await write([for (final i in items) i.id == item.id ? i.copyWith(completed: done) : i]);
    if (!mounted) return;
    if (!ok) {
      setState(() => done ? _checked.remove(key) : _checked.add(key));
      return;
    }
    ref.invalidate(realtimeAttendanceListProvider);
    if (done) {
      ToastHelper.showSuccess(
        context,
        l10n.redesignTodayTodoChecked(item.text),
        action: ToastAction(label: l10n.redesignTodayTodoUndo, onPressed: () => _check(attendance, item, done: false)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final types = widget.types;
    final next = widget.upcoming.firstOrNull;
    final nextIsToday = next != null && _isToday(next);

    final pending = ref.watch(pendingPlayersProvider).valueOrNull ?? const <Person>[];
    final tenantId = ref.watch(currentTenantProvider)?.id;
    final critical =
        rdLoadedValue(ref.watch(criticalPlayersProvider))?.where((x) => !x.paused && x.tenantId == tenantId).toList() ??
        const <Person>[];
    final unrecorded = ref.watch(rdUnrecordedProvider).valueOrNull ?? const <int>[];
    final counts = ref.watch(rdUpcomingCountsProvider).valueOrNull ?? const <int, RdStatusCounts>{};
    final all = ref.watch(realtimeAttendanceListProvider).valueOrNull ?? const <Attendance>[];
    final prep = ref.watch(canViewAttendanceChecklistProvider)
        ? rdDuePrepTasks(all.where((a) => a.id != null && !a.archived && !_eventOver(a, types)))
            .where((t) => !_checked.contains('${t.attendance.id}/${t.item.id}'))
            .toList()
        : const <({Attendance attendance, ChecklistItem item})>[];

    // Open answers shortly before the deadline (the next Termin has its
    // own "Erinnern" in its card).
    final remind = [
      for (final a in widget.upcoming.skip(1))
        if (a.id != null)
          if (counts[a.id] case final c?)
            if (rdNeedsReminder(
              start: rdEventInfo(a, ref.watch(rdAttendanceTypeProvider(a.typeId))).start,
              deadline: a.deadline,
              open: c.open,
              expectsAnswers: rdEventExpectsAnswers(ref.watch(rdAttendanceTypeProvider(a.typeId))),
            ))
              (attendance: a, open: c.open),
    ].take(_maxRemindRows).toList();

    String eventLabel(Attendance a) => [
          rdEventInfo(a, ref.watch(rdAttendanceTypeProvider(a.typeId))).title,
          if (EventListUtils.parse(a.date) case final d?) '${d.day}.${d.month}.',
        ].join(' ');

    final rows = <Widget>[
      if (unrecorded.isNotEmpty)
        _TodoRow(
          key: const Key('rd-today-todo-unrecorded'),
          icon: RdRowIcon(Icons.edit_note_rounded, color: p.late, background: p.lateSoft),
          title: l10n.redesignTodayUnrecorded(unrecorded.length),
          subtitle: _unrecordedLine(ref, unrecorded),
          action: l10n.redesignTodayTodoRecord,
          // The one main button of the page, unless the next Termin is today.
          primary: !nextIsToday,
          // Newest first: the one most likely still to be recorded.
          onAction: () => context.push(RedesignRoutes.event(unrecorded.last, record: true)),
        ),
      for (final r in remind) _remindRow(context, r.attendance, r.open, eventLabel(r.attendance)),
      if (prep.length > _maxPrepRows)
        _TodoRow(
          key: const Key('rd-today-prep'),
          icon: RdRowIcon(Icons.checklist_rounded, color: p.late, background: p.lateSoft),
          title: l10n.redesignTodayPrepDue(prep.length),
          subtitle: _prepLine(ref, prep.first),
          badge: RdCountBadge(prep.length, tone: RdTone.late),
          onTap: () => context.push(RedesignRoutes.event(prep.first.attendance.id!)),
        )
      else
        for (final t in prep)
          _TodoRow(
            key: Key('rd-today-prep-${t.attendance.id}-${t.item.id}'),
            icon: RdRowIcon(Icons.checklist_rounded, color: p.late, background: p.lateSoft),
            title: t.item.text,
            subtitle: l10n.redesignTodayTodoPrep(eventLabel(t.attendance)),
            pill: RdPill(
              rdChecklistDueText(l10n, t.item),
              tone: rdChecklistDue(t.item) == RdDue.overdue ? RdTone.absent : RdTone.late,
            ),
            action: l10n.redesignTodayTodoCheck,
            onAction: () => _check(t.attendance, t.item),
            onTap: () => context.push(RedesignRoutes.event(t.attendance.id!)),
          ),
      if (pending.isNotEmpty)
        _TodoRow(
          key: const Key('rd-today-todo-pending'),
          icon: RdRowIcon(Icons.person_add_alt_1_outlined, color: p.primary, background: p.soft),
          title: l10n.redesignTodayPending(pending.length),
          subtitle: l10n.redesignTodayPendingHint,
          badge: RdCountBadge(pending.length),
          onTap: () => context.push(RedesignRoutes.approvalsFrom('heute')),
        ),
      if (critical.isNotEmpty)
        _TodoRow(
          key: const Key('rd-today-todo-critical'),
          icon: RdRowIcon(Icons.warning_amber_rounded, color: p.absent, background: p.absentSoft),
          title: l10n.redesignTodayCritical(critical.length),
          subtitle: _criticalNames(l10n, critical),
          badge: RdCountBadge(critical.length, tone: RdTone.absent),
          onTap: () => context.push(RedesignRoutes.criticalMembers(from: 'heute')),
        ),
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionTitle(l10n.redesignTodayTodo, count: rows.length),
          if (rows.isEmpty)
            RdCard(
              key: const Key('rd-today-todo-none'),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Icon(Icons.check_circle_outline, size: 20, color: p.present),
                  const SizedBox(width: 10),
                  Expanded(child: Text(l10n.redesignTodayTodoNone, style: RdType.meta(p, size: 14))),
                ],
              ),
            )
          else
            RdCard(
              padding: EdgeInsets.zero,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(p.cardRadius),
                child: Column(
                  children: [
                    for (var i = 0; i < rows.length; i++) ...[
                      if (i > 0) Divider(height: 1, thickness: 1, color: p.line, indent: 58),
                      rows[i],
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _remindRow(BuildContext context, Attendance a, int open, String label) {
    final p = context.rd;
    final l10n = context.l10n;
    final id = a.id!;
    final type = ref.watch(rdAttendanceTypeProvider(a.typeId));
    final info = rdEventInfo(a, type);
    final hasTime = (a.startTime ?? type?.startTime)?.isNotEmpty ?? false;
    final people = ref.watch(rdOpenPersonsProvider(id)).valueOrNull;
    final count = people?.length ?? open;
    final deadline = rdOpenDeadline(a.deadline);
    return _TodoRow(
      key: Key('rd-today-todo-remind-$id'),
      icon: RdRowIcon(Icons.notifications_active_outlined, color: p.softText, background: p.soft),
      title: l10n.redesignTodayTodoRemind(count, label),
      subtitle: [
        if (deadline != null) l10n.redesignTodayDeadline(rdDeadlineLabel(deadline)),
        if (people != null && people.isNotEmpty) _criticalNames(l10n, people, shown: 3),
      ].join(' · '),
      action: l10n.redesignCountersRemind,
      onAction: () => showRdRemindOpenSheet(
        context,
        attendanceId: id,
        title: info.title,
        when: rdRemindWhen(info.start, hasTime: hasTime),
      ),
    );
  }
}

bool _isToday(Attendance a, {DateTime? now}) {
  final d = EventListUtils.parse(a.date);
  final n = now ?? DateTime.now();
  return d != null && d.year == n.year && d.month == n.month && d.day == n.day;
}

/// "Nächste Termine": the Termine after the next one with their answers,
/// holidays in between and the month where it changes.
class _UpcomingSection extends ConsumerWidget {
  const _UpcomingSection({required this.upcoming, required this.types});

  final List<Attendance> upcoming;
  final List<AttendanceType> types;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    if (upcoming.length < 2) return const SizedBox.shrink();
    final holidays = ref.watch(holidaysProvider).valueOrNull;
    final entries = rdUpcomingEntries(
      upcoming.skip(1).toList(),
      holidays: holidays?.schoolHolidays ?? const [],
      after: EventListUtils.parse(upcoming.first.date),
    );
    final counts = ref.watch(rdUpcomingCountsProvider).valueOrNull ?? const <int, RdStatusCounts>{};
    Widget line(RdUpcomingEntry e) {
      if (e.attendance case final a?) {
        return _UpcomingRow(attendance: a, types: types, counts: a.id == null ? null : counts[a.id]);
      }
      if (e.holiday case final h?) return _HolidayRow(holiday: h);
      return Padding(
        padding: const EdgeInsets.fromLTRB(78, 12, 14, 0),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: RdEyebrow(DateFormat.MMMM(currentIntlLocale()).format(e.month!).toUpperCase(), color: p.text2),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionTitle(
          l10n.redesignTodayUpcoming,
          link: l10n.redesignTodayAllEvents,
          onLink: () => context.go(RedesignRoutes.events),
        ),
        RdCard(
          padding: EdgeInsets.zero,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(p.cardRadius),
            child: Column(
              children: [
                for (var i = 0; i < entries.length; i++) ...[
                  // A month name belongs to the Termin below it: no line between.
                  if (i > 0 && entries[i - 1].month == null) Divider(height: 1, thickness: 1, color: p.line),
                  line(entries[i]),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _UpcomingRow extends ConsumerWidget {
  const _UpcomingRow({required this.attendance, required this.types, this.counts});

  final Attendance attendance;
  final List<AttendanceType> types;
  final RdStatusCounts? counts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final a = attendance;
    final type = ref.watch(rdAttendanceTypeProvider(a.typeId));
    final info = rdEventInfo(a, type);
    final meta = [info.timeRange, info.place].where((s) => s.isNotEmpty).join(' · ');
    final c = counts;
    final deadline = c != null && c.open > 0 ? rdOpenDeadline(a.deadline) : null;
    final stacked = MediaQuery.textScalerOf(context).scale(16) > 20;
    final answers = c == null || c.total == 0
        ? const SizedBox.shrink()
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              RdStatusBar(
                // Same order as the numbers below.
                segments: [
                  RdBarSegment(c.present, p.present),
                  RdBarSegment(c.excused, p.excused),
                  RdBarSegment(c.lateAnnounced, p.late),
                  RdBarSegment(c.absent, p.absent),
                  RdBarSegment(c.open, p.track),
                ],
                total: c.total,
                semanticLabel: '',
              ),
              const SizedBox(height: 6),
              RdStatusCounters(counters: rdAnswerCounters(context, c), semanticLabel: '', inline: true),
            ],
          );
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(info.title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: p.text)),
        if (meta.isNotEmpty) ...[const SizedBox(height: 2), Text(meta, style: RdType.meta(p, size: 13))],
        if (deadline != null) ...[
          const SizedBox(height: 6),
          RdPill(l10n.redesignTodayDeadline(rdDeadlineLabel(deadline))),
        ],
        if (stacked) ...[const SizedBox(height: 8), answers],
      ],
    );
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: a.id == null ? null : () => context.push(RedesignRoutes.event(a.id!)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              RdEventDateBox(date: a.date, durationDays: rdAttendanceDurationDays(a, types)),
              const SizedBox(width: 12),
              Expanded(flex: 5, child: text),
              if (!stacked) ...[const SizedBox(width: 16), Expanded(flex: 5, child: answers)],
              const SizedBox(width: 6),
              Icon(Icons.chevron_right, size: 20, color: p.text2),
            ],
          ),
        ),
      ),
    );
  }
}

class _HolidayRow extends StatelessWidget {
  const _HolidayRow({required this.holiday});

  final Holiday holiday;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final f = DateFormat('d.M.');
    final same = holiday.startDate.year == holiday.endDate.year &&
        holiday.startDate.month == holiday.endDate.month &&
        holiday.startDate.day == holiday.endDate.day;
    final range = same ? f.format(holiday.startDate) : '${f.format(holiday.startDate)}–${f.format(holiday.endDate)}';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Row(
        children: [
          SizedBox(width: 52, child: Icon(Icons.event_busy_outlined, size: 18, color: p.text2)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              context.l10n.redesignTodayHoliday(holiday.name, range),
              style: RdType.meta(p, size: 13),
            ),
          ),
        ],
      ),
    );
  }
}

/// The Ablauf of the next Termin, short (the whole one opens on a tap,
/// live on the day).
class _NextPlanSection extends ConsumerWidget {
  const _NextPlanSection({required this.attendance});

  final Attendance attendance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = rdPlanOf(attendance);
    if (plan == null) return const SizedBox.shrink();
    final songs = ref.watch(songsProvider).valueOrNull ?? const <Song>[];
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionTitle(context.l10n.redesignEventPlanSection),
          Semantics(
            button: true,
            label: context.l10n.redesignEventPlan,
            child: GestureDetector(
              key: const Key('rd-today-plan'),
              behavior: HitTestBehavior.opaque,
              onTap: () => openAttendancePlanViewer(context, attendance, songs: songs),
              child: RdPlanTimeline(day: EventListUtils.parse(attendance.date), plan: plan, limit: 4),
            ),
          ),
        ],
      ),
    );
  }
}

/// The Werke of the next Termin (its own, else those of the next Auftritt).
class _NextWorksSection extends ConsumerWidget {
  const _NextWorksSection({required this.attendance});

  final Attendance attendance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final id = attendance.id;
    final type = ref.watch(rdAttendanceTypeProvider(attendance.typeId));
    if (id == null || !rdShowsProgram(ref, type)) return const SizedBox.shrink();
    final works = ref.watch(rdEventWorksProvider(id)).valueOrNull;
    if (works == null || works.entries.isEmpty) return const SizedBox.shrink();
    final songs = {for (final s in ref.watch(songsProvider).valueOrNull ?? const <Song>[]) s.id: s};
    final source = works.own ? null : works.source;
    String? sourceLabel;
    if (source != null) {
      final d = EventListUtils.parse(source.att.date);
      sourceLabel = [if (source.name.isNotEmpty) source.name, if (d != null) '${d.day}.${d.month}.'].join(' · ');
    }
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionTitle(l10n.redesignEventWorks, count: works.entries.length),
          if (sourceLabel != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(l10n.redesignEventWorksFrom(sourceLabel), style: RdType.meta(p, size: 13)),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in works.entries)
                _WorkChip(name: e.songName, number: songs[e.songId]?.fullNumber ?? '', songId: e.songId),
            ],
          ),
        ],
      ),
    );
  }
}

class _WorkChip extends StatelessWidget {
  const _WorkChip({required this.name, required this.number, required this.songId});

  final String name;
  final String number;
  final int songId;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return Material(
      color: p.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: p.line)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(RedesignRoutes.work(songId)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 36),
          child: Padding(
            padding: EdgeInsets.fromLTRB(number.isEmpty ? 12 : 5, 5, 12, 5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (number.isNotEmpty) ...[RdInitials(number, size: 26, square: true), const SizedBox(width: 8)],
                Flexible(
                  child: Text(name, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: p.text)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Upcoming birthdays (the coming 7 days) as links to the person, for the
/// head of the desktop "Heute". They wrap below the date when space is
/// short; more than [max] show as "+2".
class RdTodayBirthdayLinks extends ConsumerWidget {
  const RdTodayBirthdayLinks({super.key, this.max = 3});

  final int max;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final soon = rdSoonBirthdays(ref.watch(dashboardBirthdaysProvider).valueOrNull ?? const []);
    if (soon.isEmpty) return const SizedBox.shrink();
    final style = TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: p.link);
    return Semantics(
      container: true,
      label: l10n.redesignTodayBirthdaysLabel,
      child: Wrap(
        spacing: 10,
        runSpacing: 2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Icon(Icons.cake_outlined, size: 16, color: p.late),
          for (final b in soon.take(max))
            InkWell(
              key: Key('rd-today-birthday-${b.person.id}'),
              borderRadius: BorderRadius.circular(6),
              onTap: b.person.id == null ? null : () => context.push(RedesignRoutes.person(b.person.id!)),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text('${b.person.firstName} (${rdBirthdayDay(l10n, b)})', style: style),
              ),
            ),
          if (soon.length > max)
            Text(l10n.redesignTodayMoreCount(soon.length - max), style: RdType.meta(p, size: 14)),
        ],
      ),
    );
  }
}

/// Birthdays of the coming 7 days, soonest first.
List<BirthdayEntry> rdSoonBirthdays(List<BirthdayEntry> all) =>
    all.where((b) => b.daysOffset >= 0 && b.daysOffset <= 7).toList()
      ..sort((a, b) => a.daysOffset.compareTo(b.daysOffset));

/// "heute", "morgen" or "Do 12.11.": always upcoming, never last week.
String rdBirthdayDay(AppLocalizations l10n, BirthdayEntry b) => switch (b.daysOffset) {
      0 => l10n.redesignPersonToday,
      1 => l10n.redesignPersonTomorrow,
      _ => '${DateFormat.E(currentIntlLocale()).format(b.date).replaceAll('.', '')} '
          '${DateFormat.Md(currentIntlLocale()).format(b.date)}',
    };
