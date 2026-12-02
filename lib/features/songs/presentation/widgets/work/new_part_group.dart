import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/logic/words.dart';
import '../../../../../core/providers/group_providers.dart';
import '../../../../../core/utils/instrument_matcher.dart';
import '../../../../../core/utils/toast_helper.dart';
import '../../../../../data/models/instrument/instrument.dart';
import '../../../../../l10n/l10n.dart';
import '../../../../../shared/widgets/adaptive/app_dialog.dart';

/// "Neues Instrument anlegen …" (choir: Stimme, general: Untergruppe), the
/// last choice of every Stimme picker of a Werk.
String rdNewPartGroupLabel(BuildContext context) =>
    '${context.l10n.redesignImportNewGroupTitle(rdGroupKindOf(context))} …';

/// "Neues Instrument …": the same in a narrow part menu (a table column).
String rdNewPartGroupShortLabel(BuildContext context) =>
    '${context.l10n.rdWordsNewGroup(rdGroupKindOf(context))} …';

/// The name to fill in for a new group from the file [fileName]: a known
/// instrument ("Alto Sax 2.pdf" → Altsaxophon), else what is left of the
/// name without the Werk ("Ave Verum - Euph.pdf" → Euph).
String? rdNewPartGroupSuggestion(String fileName, {String? workName, bool isChoir = false}) =>
    InstrumentMatcher.knownGroup(fileName, isChoir: isChoir) ??
    InstrumentMatcher.partTerm(fileName, workName: workName);

/// Asks for the name of a new group (filled in with [suggestion]).
/// Null on "Abbrechen" or an empty name.
Future<String?> rdAskNewPartGroupName(BuildContext context, {String? suggestion}) async {
  final kind = rdGroupKindOf(context);
  final name = await showAppPrompt(
    context,
    title: context.l10n.redesignImportNewGroupTitle(kind),
    hint: context.l10n.instrumentsGroupPh,
    initialValue: suggestion,
    confirmText: context.l10n.commonCreate,
  );
  final trimmed = name?.trim() ?? '';
  return trimmed.isEmpty ? null : trimmed;
}

/// "Neues Instrument anlegen …" in a Stimme picker of a Werk: asks for the
/// name and creates the group right away. A group of that name in [groups]
/// is taken instead of a second one. Null on "Abbrechen"; a failure is
/// shown as a toast.
Future<Group?> rdCreatePartGroup(
  BuildContext context,
  WidgetRef ref, {
  required List<Group> groups,
  String? suggestion,
}) async {
  // Bound before the first await (tenant switch safety).
  final notifier = ref.read(groupNotifierProvider.notifier);
  final kind = rdGroupKindOf(context);
  final l10n = context.l10n;
  final name = await rdAskNewPartGroupName(context, suggestion: suggestion);
  if (name == null || !context.mounted) return null;
  final same = groups.where((g) => g.id != null && g.name.trim().toLowerCase() == name.toLowerCase());
  if (same.isNotEmpty) return same.first;
  final created = await notifier.createGroup({'name': name, 'maingroup': false});
  if (created?.id == null) {
    if (context.mounted) ToastHelper.showError(context, l10n.rdWordsNewGroupFailed(kind, name));
    return null;
  }
  return created;
}
