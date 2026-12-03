part of 'person_page.dart';

enum _PersonMenuAction { pause, transfer, leave, assignMe }

/// "•••" next to "Bearbeiten" (like a Termin): Pausieren / Wieder aktiv,
/// In andere Gruppe übertragen, Austritt eintragen and, while the signed-in
/// user has no member here, Meinen Benutzer zuweisen. "Person löschen" is at
/// the bottom of "Bearbeiten"; Abwesenheiten have their own section.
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
        AppActionSheetAction(
          value: _PersonMenuAction.pause,
          icon: person.paused ? Icons.play_arrow_outlined : Icons.pause,
          label: person.paused ? l10n.redesignPersonResume : l10n.redesignPersonPause,
          subtitle: person.paused ? l10n.rdPersonResumeHint : l10n.rdPersonPauseHint,
        ),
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
      case _PersonMenuAction.pause:
        await rdTogglePause(context, ref, person);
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

/// Abwesenheiten (Dienstplan): the entered ones (tap to delete) and
/// "Abwesenheit hinzufügen" right in the list, "Regelmäßig verhindert" with
/// duty types.
class _AbsencesSection extends ConsumerWidget {
  const _AbsencesSection({required this.person});

  final Person person;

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
    final absences = ref.watch(playerAbsencesByPersonIdProvider(id)).valueOrNull ?? const <PlayerAbsence>[];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RdGroupLabel(absences.isEmpty ? l10n.personAbsences : l10n.personAbsencesCount(absences.length)),
          RdGroupedList(
            children: [
              for (final a in absences)
                RdListRow(
                  title: '${_fmt(a.fromDate)} – ${_fmt(a.untilDate)}',
                  subtitle: a.reason.isEmpty ? null : a.reason,
                  trailing: Icon(Icons.delete_outline, color: p.absent),
                  showChevron: false,
                  onTap: () => deletePlannedAbsenceFlow(context, ref, a),
                ),
              RdListRow(
                key: const Key('rd-person-add-absence'),
                title: l10n.personAddAbsence,
                leading: Icon(Icons.add_circle_outline, color: p.softText),
                onTap:
                    () => addPlannedAbsenceFlow(
                      context,
                      ref,
                      personId: id,
                      showLongAbsenceHint: true,
                      forOther: true,
                      firstName: person.firstName,
                    ),
              ),
              if (ref.watch(hasDutyTypesProvider))
                RdListRow(
                  title: l10n.signoutRegularlyUnavailable,
                  leading: Icon(Icons.event_busy_outlined, color: p.softText),
                  onTap:
                      () => openUnavailabilityPage(context, personId: id, personName: person.fullName, forOther: true),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
