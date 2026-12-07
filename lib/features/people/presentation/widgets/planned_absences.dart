import 'package:flutter/material.dart';
import 'package:attendix/core/theme/app_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/providers/person_detail_providers.dart' show personProvider, upcomingAttendancesProvider;
import '../../../../core/providers/player_absence_providers.dart';
import '../../../../core/providers/tenant_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/dialog_helper.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../../data/models/player_absence/player_absence.dart';
import '../../../../data/models/person/person.dart';
import '../../../attendance/presentation/widgets/event/absence_sheet.dart' show WeeklyAbsenceInput, showRdAbsenceInputSheet;
import '../../../duty/presentation/pages/unavailability_page.dart' show saveWeeklyAbsence;
import 'members/person_lifecycle.dart' show rdPausePerson;
import 'pause_person_sheet.dart' show PauseInput;
import '../../../../l10n/l10n.dart';
import 'ion/ion_widgets.dart';

DateFormat get _dateFormat => DateFormat(dateFmt());

String _fmt(String isoDate) {
  final d = DateTime.tryParse(isoDate);
  return d == null ? isoDate : _dateFormat.format(d);
}

/// Toast text after entering an absence (Ionic: signout.absenceEntered[Count]).
String absenceEnteredMessage(int count) {
  if (count <= 0) return l10nWithoutContext.signoutAbsenceEntered;
  return l10nWithoutContext.signoutAbsenceEnteredCount(count);
}

/// Input of the "Abwesenheit eintragen" sheet.
class AbsenceInput {
  const AbsenceInput({
    required this.reason,
    required this.fromDate,
    required this.untilDate,
  });

  final String reason;

  /// YYYY-MM-DD
  final String fromDate;

  /// YYYY-MM-DD
  final String untilDate;
}

/// "Abwesenheit eintragen" for someone else: opens the sheet and saves
/// what it returns: a period as Entschuldigt (excuses the coming Termine,
/// toast with the count), a pause ([allowPause], needs [person]) or a rule
/// for fixed weekdays. [allowExcuse]: the right to enter absences (also
/// for "Jede Woche"). Returns true on success.
Future<bool> addPlannedAbsenceFlow(
  BuildContext context,
  WidgetRef ref, {
  required int personId,
  String? firstName,
  Person? person,
  bool allowExcuse = true,
  bool allowPause = false,
}) async {
  // The person belongs to this group: nothing is saved after a switch.
  final tenantId = ref.read(currentTenantIdProvider);
  final l10n = context.l10n;
  final name = (firstName ?? ref.read(personProvider(personId)).valueOrNull?.firstName ?? '').trim();
  final result = await showRdAbsenceInputSheet(
    context,
    personId: personId,
    title: name.isNotEmpty ? l10n.redesignAbsenceForOther(name) : l10n.redesignAbsenceTitle,
    firstName: name,
    allowExcuse: allowExcuse,
    allowPause: allowPause && person != null,
  );
  if (result == null || !context.mounted) return false;
  if (ref.read(currentTenantIdProvider) != tenantId) return false;

  switch (result) {
    case PauseInput input:
      return rdPausePerson(context, ref, person!, input);
    case WeeklyAbsenceInput input:
      return saveWeeklyAbsence(context, ref, personId: personId, input: input, firstName: name);
    case AbsenceInput input:
      final count = await ref.read(playerAbsenceNotifierProvider.notifier).addAbsence(
            personId: personId,
            fromDate: input.fromDate,
            untilDate: input.untilDate,
            reason: input.reason,
          );
      if (!context.mounted) return count != null;
      if (count == null) {
        ToastHelper.showError(context, context.l10n.personFlutterAbsenceSaveFailed);
        return false;
      }
      ref.invalidate(upcomingAttendancesProvider(personId));
      ToastHelper.showSuccess(context, absenceEnteredMessage(count));
      return true;
  }
  return false;
}

/// Confirms and deletes an absence (resets excused attendances).
Future<bool> deletePlannedAbsenceFlow(
  BuildContext context,
  WidgetRef ref,
  PlayerAbsence absence, {
  bool selfService = false,
  Future<Set<String>?> Function()? onlyIds,
}) async {
  // [onlyIds] are ids of the current group: abort when the group changes
  // before the delete is sent.
  final tenantId = ref.read(currentTenantIdProvider);
  final confirmed = await DialogHelper.showConfirmation(
    context,
    title: context.l10n.signoutDeleteAbsence,
    message: selfService
        ? context.l10n.signoutDeleteAbsenceMessage
        : context.l10n.personDeleteAbsenceMessage,
    confirmText: context.l10n.commonDelete,
    isDestructive: true,
  );
  if (!confirmed || !context.mounted) return false;

  Set<String>? ids;
  try {
    if (onlyIds != null) {
      ids = await onlyIds();
      if (ref.read(currentTenantIdProvider) != tenantId) {
        throw StateError('Instanz während des Löschens gewechselt');
      }
    }
  } catch (_) {
    if (context.mounted) {
      ToastHelper.showError(context, context.l10n.personFlutterAbsenceDeleteFailed);
    }
    return false;
  }
  if (!context.mounted) return false;
  final ok = await ref
      .read(playerAbsenceNotifierProvider.notifier)
      .deleteAbsence(absence, onlyIds: ids);
  if (!context.mounted) return ok;
  if (ok) {
    ref.invalidate(upcomingAttendancesProvider(absence.personId));
    ToastHelper.showSuccess(context, context.l10n.signoutAbsenceDeleted);
  } else {
    ToastHelper.showError(context, context.l10n.personFlutterAbsenceDeleteFailed);
  }
  return ok;
}

/// One absence row: "dd.MM.yyyy – dd.MM.yyyy" + reason + delete button.
class PlannedAbsenceTile extends StatelessWidget {
  const PlannedAbsenceTile({
    super.key,
    required this.absence,
    required this.onDelete,
  });

  final PlayerAbsence absence;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text('${_fmt(absence.fromDate)} – ${_fmt(absence.untilDate)}'),
      subtitle: absence.reason.isNotEmpty ? Text(absence.reason) : null,
      trailing: IconButton(
        icon: Icon(AppIcons.deleteOutline, color: AppColors.danger),
        tooltip: context.l10n.signoutDeleteAbsence,
        onPressed: onDelete,
      ),
    );
  }
}

/// Person detail: "Abwesenheiten" accordion (Ionic person.page absences).
/// Only rendered when the current user may manage planned absences.
class PlannedAbsencesAccordion extends ConsumerStatefulWidget {
  const PlannedAbsencesAccordion({
    super.key,
    required this.personId,
    this.extra = const [],
  });

  final int personId;

  /// UX_PEOPLE: further items at the end of the list (Ionic: "Regelmäßig
  /// verhindert" when the tenant uses duty types).
  final List<Widget> extra;

  @override
  ConsumerState<PlannedAbsencesAccordion> createState() =>
      _PlannedAbsencesAccordionState();
}

class _PlannedAbsencesAccordionState
    extends ConsumerState<PlannedAbsencesAccordion> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final canManage = ref.watch(canManagePlannedAbsencesProvider);
    if (!canManage) return const SizedBox.shrink();

    final absences =
        ref.watch(playerAbsencesByPersonIdProvider(widget.personId)).valueOrNull ??
            const <PlayerAbsence>[];

    return IonAccordion(
      title: absences.isNotEmpty
                  ? context.l10n.personAbsencesCount(absences.length)
                  : context.l10n.personAbsences,
      expanded: _isExpanded,
      onToggle: () => setState(() => _isExpanded = !_isExpanded),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final absence in absences)
              PlannedAbsenceTile(
                absence: absence,
                onDelete: () => deletePlannedAbsenceFlow(context, ref, absence),
              ),
            if (absences.isEmpty)
              ListTile(
                title: Text(
                  context.l10n.personNoAbsences,
                  style: TextStyle(color: AppColors.mediumOf(context)),
                ),
              ),
            ListTile(
              leading: Icon(AppIcons.addCircleOutline, color: AppColors.primary),
              title: Text(
                context.l10n.personAddAbsence,
                style: const TextStyle(color: AppColors.primary),
              ),
              onTap: () => addPlannedAbsenceFlow(context, ref, personId: widget.personId),
            ),
            ...widget.extra,
          ],
      ),
    );
  }
}
