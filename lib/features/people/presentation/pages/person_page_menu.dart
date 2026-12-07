part of 'person_page.dart';

enum _PersonMenuAction { transfer, leave, assignMe }

/// "•••" next to "Bearbeiten" (like a Termin): In andere Gruppe übertragen,
/// Austritt eintragen and, while the signed-in user has no member here,
/// Meinen Benutzer zuweisen. "Person löschen" is at the bottom of
/// "Bearbeiten"; Abwesenheiten and Pausieren have their own section.
class _PersonMenuButton extends ConsumerWidget {
  const _PersonMenuButton({required this.person, this.onClose});

  final Person person;

  /// Closes the page after the person left (embedded on the right of
  /// another list) instead of popping the route.
  final VoidCallback? onClose;

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final role = ref.read(effectiveRoleProvider);
    final lead = role.isAdmin || role.isResponsible;
    // Like "Person löschen": nobody ends their own membership here (it
    // would take away their own access to the group).
    final isSelf = rdIsOwnPerson(ref, person);
    final canTransfer = lead && await rdCanTransferPerson(ref);
    if (!context.mounted) return;
    final action = await showAppActionSheet<_PersonMenuAction>(
      context,
      title: '${person.firstName} ${person.lastName}'.trim(),
      message: lead ? l10n.rdPersonMenuDeleteHint : null,
      actions: [
        if (canTransfer)
          AppActionSheetAction(
            value: _PersonMenuAction.transfer,
            icon: Icons.drive_file_move_outline,
            label: l10n.redesignPersonFormTransferOther,
            subtitle: l10n.rdPersonTransferHint,
          ),
        if (lead && rdCanAssignMyAccount(ref, person))
          AppActionSheetAction(
            value: _PersonMenuAction.assignMe,
            icon: Icons.person_pin_outlined,
            label: l10n.personAssignMyUser,
          ),
        if (!isSelf)
          AppActionSheetAction(
            value: _PersonMenuAction.leave,
            icon: Icons.archive_outlined,
            label: l10n.rdPersonLeave,
            subtitle: l10n.rdPersonLeaveHint,
          ),
      ],
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case _PersonMenuAction.transfer:
        final result = await rdTransferPerson(context, ref, person);
        if (result == PersonTransferResult.moved && context.mounted) _leavePage(context);
      case _PersonMenuAction.assignMe:
        await rdAssignMyAccount(context, ref, person);
      case _PersonMenuAction.leave:
        final left = await rdLeavePerson(context, ref, person);
        if (left && context.mounted) _leavePage(context);
    }
  }

  void _leavePage(BuildContext context) {
    if (onClose != null) return onClose!();
    context.canPop() ? context.pop() : context.go(RedesignRoutes.members);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => RdCircleButton(
    key: const Key('rd-person-menu'),
    icon: Icons.more_horiz,
    label: context.l10n.redesignEventMenu,
    onPressed: () => _open(context, ref),
  );
}

/// "Jeden Montag und Mittwoch" for the ISO [weekdays] of a rule.
String rdWeekdaysText(AppLocalizations l10n, List<int> weekdays) {
  final names = [for (final d in weekdays) if (d >= 1 && d <= 7) weekdayLongNames[d - 1]];
  if (names.isEmpty) return '';
  final days =
      names.length == 1 ? names.first : '${names.take(names.length - 1).join(', ')} ${l10n.redesignAbsenceAnd} ${names.last}';
  return l10n.redesignAbsenceEvery(days);
}

/// Abwesenheiten: a running pause on top ("Beenden"), the entered periods
/// (tap to delete), the rules for fixed weekdays (tap to edit) and
/// "Abwesenheit eintragen", which asks "Einmal" or "Jede Woche" and how a
/// period counts (Entschuldigt or Pausieren). [canAbsence]: the right to
/// enter and change absences; [canPause]: may pause (everybody who edits
/// people). Others only read the entries.
class _AbsencesSection extends ConsumerWidget {
  const _AbsencesSection({required this.person, required this.canAbsence, required this.canPause});

  final Person person;
  final bool canAbsence;
  final bool canPause;

  String _fmt(String iso) {
    final d = DateTime.tryParse(iso);
    return d == null ? iso : DateFormat(dateFmt()).format(d);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final id = person.id;
    if (id == null) return const SizedBox.shrink();
    final long = DateFormat.yMMMd(currentIntlLocale());
    final absences = ref.watch(playerAbsencesByPersonIdProvider(id)).valueOrNull ?? const <PlayerAbsence>[];
    final rules = ref.watch(unavailabilityByPersonProvider(id)).valueOrNull ?? const <PersonUnavailability>[];
    final types = {
      for (final t in ref.watch(attendanceTypesProvider).valueOrNull ?? const <AttendanceType>[])
        if (t.id != null) t.id!: t.name,
    };
    final since = rdPauseSince(person);
    final pausedUntil = DateTime.tryParse(person.pausedUntil ?? '');
    final count = absences.length + rules.length + (person.paused ? 1 : 0);

    Widget icon(IconData icon) => RdRowIcon(icon);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RdGroupLabel(count == 0 ? l10n.personAbsences : l10n.personAbsencesCount(count)),
          RdGroupedList(
            children: [
              if (person.paused)
                RdListRow(
                  key: const Key('rd-person-pause'),
                  leading: icon(Icons.pause),
                  title: since == null ? l10n.redesignPersonPaused : l10n.redesignAbsencePausedSince(long.format(since)),
                  subtitle: pausedUntil == null
                      ? l10n.redesignPersonPausedOpen
                      : l10n.redesignAbsenceUntil(long.format(pausedUntil)),
                  showChevron: false,
                  trailing:
                      canPause
                          ? TextButton(
                            key: const Key('rd-person-resume'),
                            onPressed: () => rdResumePerson(context, ref, person),
                            child: Text(l10n.redesignAbsenceEnd),
                          )
                          : null,
                ),
              for (final a in absences)
                RdListRow(
                  leading: icon(Icons.event_busy_outlined),
                  title: '${_fmt(a.fromDate)} – ${_fmt(a.untilDate)}',
                  subtitle: a.reason.isEmpty ? null : a.reason,
                  trailing: canAbsence ? Icon(Icons.delete_outline, color: p.absent) : null,
                  showChevron: false,
                  onTap: canAbsence ? () => deletePlannedAbsenceFlow(context, ref, a) : null,
                ),
              for (final r in rules)
                RdListRow(
                  leading: icon(Icons.event_repeat_outlined),
                  title: rdWeekdaysText(l10n, r.weekdays),
                  subtitle: [
                    if (r.reason.trim().isNotEmpty) r.reason.trim(),
                    r.typeIds.isEmpty
                        ? l10n.redesignAbsenceAllTermine
                        : r.typeIds.map((t) => types[t]).whereType<String>().join(', '),
                    if (DateTime.tryParse(r.validUntil ?? '') case final until?)
                      l10n.redesignAbsenceUntil(long.format(until))
                    else
                      l10n.redesignAbsenceUnlimited,
                  ].where((s) => s.isNotEmpty).join(' · '),
                  showChevron: canAbsence,
                  onTap:
                      canAbsence
                          ? () => openUnavailabilityPage(context, personId: id, personName: person.fullName, forOther: true)
                          : null,
                ),
              if (canAbsence || (canPause && !person.paused))
                RdListRow(
                key: const Key('rd-person-add-absence'),
                title: l10n.redesignMeAbsence,
                leading: Icon(Icons.add_circle_outline, color: p.softText),
                onTap:
                    () => addPlannedAbsenceFlow(
                      context,
                      ref,
                      personId: id,
                      firstName: person.firstName,
                      person: person,
                      allowExcuse: canAbsence,
                      allowPause: canPause && !person.paused,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
