import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/config/supabase_config.dart';
import '../../../../../core/providers/attendance_providers.dart' show playerAttendancePercentagesProvider;
import '../../../../../core/providers/organisation_providers.dart';
import '../../../../../core/providers/person_detail_providers.dart' show personProvider;
import '../../../../../core/providers/player_providers.dart';
import '../../../../../core/providers/realtime_providers.dart';
import '../../../../../core/providers/self_service_providers.dart' show currentSelfServicePlayerProvider;
import '../../../../../core/providers/tenant_providers.dart';
import '../../../../../core/providers/user_registration_providers.dart';
import '../../../../../core/services/error_reporter.dart';
import '../../../../../core/utils/demo_guard.dart';
import '../../../../../core/utils/error_message.dart';
import '../../../../../core/utils/toast_helper.dart';
import '../../../../../data/models/person/person.dart';
import '../../../../../l10n/l10n.dart';
import '../../../../settings/data/left_players_actions.dart' show leftPlayersProvider;
import '../../../../../shared/widgets/adaptive/adaptive.dart' show showAppConfirm;
import '../pause_person_sheet.dart' show PauseInput, pausePersonFlow;
import '../person_transfer_sheet.dart';
import 'pause_sheets.dart' show showRdArchiveSheet;

/// What happens with a person as a whole (the "•••" of the person page):
/// Pausieren / Wieder aktiv, In andere Gruppe übertragen, Austritt
/// eintragen, Meinen Benutzer zuweisen. Every write goes through the
/// group's repository (id + tenantId).

/// The person and the lists that show it are read again (not realtime: a
/// person who left must leave the lists that offer "Fehlende Accounts
/// anlegen" and show up in the Archiv right away).
void rdRefreshPerson(ProviderContainer container, Person person) {
  if (person.id != null) container.invalidate(personProvider(person.id!));
  container.invalidate(realtimePlayersProvider);
  container.invalidate(playerAttendancePercentagesProvider);
  container.invalidate(playersProvider);
  container.invalidate(leftPlayersProvider);
  container.invalidate(archivedPlayersProvider);
}

/// Pausieren from the "Abwesenheit" sheet ([input]): the person leaves
/// the coming Termine, optionally also in the other groups. True when
/// paused.
Future<bool> rdPausePerson(BuildContext context, WidgetRef ref, Person person, PauseInput input) async {
  if (DemoGuard.blocked()) return false; // DEMO_GUARD
  final container = ProviderScope.containerOf(context, listen: false);
  final paused = await pausePersonFlow(context, ref, person, input: input);
  if (paused) rdRefreshPerson(container, person);
  return paused;
}

/// "Beenden" of a running pause: asks, then the person is back in the
/// coming Termine.
Future<void> rdResumePerson(BuildContext context, WidgetRef ref, Person person) async {
  if (DemoGuard.blocked()) return; // DEMO_GUARD
  final container = ProviderScope.containerOf(context, listen: false);
  final repo = ref.read(playerRepositoryWithTenantProvider);
  final l10n = context.l10n;
  final confirmed = await showAppConfirm(
    context,
    title: l10n.redesignAbsenceEndPauseTitle(person.firstName),
    message: l10n.rdPersonResumeHint,
    confirmText: l10n.redesignAbsenceEnd,
  );
  if (!confirmed || !context.mounted) return;
  try {
    await repo.unpausePlayer(person, historyText: l10n.peopleActiveAgain);
    rdRefreshPerson(container, person);
    if (context.mounted) ToastHelper.showSuccess(context, l10n.personReactivated);
  } catch (e) {
    if (context.mounted) ToastHelper.showError(context, l10n.peopleFlutterErrorWith(friendlyErrorMessage(e)));
  }
}

/// "Austritt eintragen" (stored as archived): date and reason, then the
/// person leaves the lists and the coming Termine and loses the access to
/// this group; Verlauf and attendance stay, the Archiv restores it.
/// True when the person left.
Future<bool> rdLeavePerson(BuildContext context, WidgetRef ref, Person person) async {
  if (DemoGuard.blocked()) return false; // DEMO_GUARD
  final container = ProviderScope.containerOf(context, listen: false);
  final repo = ref.read(playerRepositoryWithTenantProvider);
  final l10n = context.l10n;
  final result = await showRdArchiveSheet(context, name: '${person.firstName} ${person.lastName}'.trim());
  if (result == null || !context.mounted) return false;
  try {
    // The Austritt is added to the Verlauf as stored (not a copy loaded
    // earlier that misses a note written meanwhile).
    final stored = person.id == null ? null : await repo.getPlayerById(person.id!);
    await repo.archivePlayer(
      stored ?? person,
      result.date.toIso8601String(),
      result.note.trim().isEmpty ? null : result.note.trim(),
    );
    rdRefreshPerson(container, person);
    if (context.mounted) ToastHelper.showSuccess(context, l10n.rdPersonLeft);
    return true;
  } catch (e) {
    if (context.mounted) ToastHelper.showError(context, l10n.peopleFlutterErrorWith(friendlyErrorMessage(e)));
    return false;
  }
}

/// Transfer needs an organisation with other groups (Ionic).
Future<bool> rdCanTransferPerson(WidgetRef ref) async {
  try {
    final org = await ref.read(currentOrganisationProvider.future);
    return org != null && (await ref.read(linkedTenantsProvider.future)).isNotEmpty;
  } catch (_) {
    return false;
  }
}

/// "In andere Gruppe übertragen": the person as stored (current history,
/// e.g. after an earlier transfer), then the sheet that asks whether the
/// person also stays here.
Future<PersonTransferResult> rdTransferPerson(BuildContext context, WidgetRef ref, Person person) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final repo = ref.read(playerRepositoryWithTenantProvider);
  Person? stored;
  try {
    if (person.id != null) stored = await repo.getPlayerById(person.id!);
  } catch (e, st) {
    ErrorReporter.report(e, st, where: 'rd_person_transfer');
  }
  if (!context.mounted) return PersonTransferResult.none;
  final result = await showPersonTransferSheet(context, stored ?? person);
  if (result != PersonTransferResult.none) rdRefreshPerson(container, person);
  return result;
}

/// The signed-in user's own member in this group.
bool rdIsOwnPerson(WidgetRef ref, Person person) =>
    person.appId != null && person.appId == ref.read(currentAuthUserIdProvider);

/// Only while the signed-in user has no member of their own in this group
/// (one login, one member) and [person] has no account.
bool rdCanAssignMyAccount(WidgetRef ref, Person person) {
  if (person.appId != null) return false;
  final own = ref.read(currentSelfServicePlayerProvider);
  return !own.isLoading && !own.hasError && own.hasValue && own.value == null;
}

/// Ionic assignMyAccount(): link the signed-in user to this person.
Future<void> rdAssignMyAccount(BuildContext context, WidgetRef ref, Person person) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final user = ref.read(supabaseClientProvider).auth.currentUser;
  if (person.id == null || user == null) return;
  // Read before the first await: the page may close meanwhile.
  final accounts = ref.read(accountCreationNotifierProvider.notifier);
  final tenantUserFuture = ref.read(currentTenantUserProvider.future);
  try {
    final tenantUser = await tenantUserFuture;
    await accounts.createAccount(person.copyWith(email: tenantUser?.email ?? user.email));
    container.invalidate(personProvider(person.id!));
    container.invalidate(realtimePlayersProvider);
    container.invalidate(currentTenantUserProvider);
    container.invalidate(currentSelfServicePlayerProvider);
    if (context.mounted) ToastHelper.showSuccess(context, context.l10n.personUserAssigned);
  } catch (e) {
    if (context.mounted) ToastHelper.showError(context, friendlyErrorMessage(e));
  }
}
