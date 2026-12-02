import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/logic/words.dart';
import '../../../../../core/providers/debug_providers.dart';
import '../../../../../core/providers/group_providers.dart';
import '../../../../../core/providers/tenant_providers.dart';
import '../../../../../core/utils/instrument_matcher.dart';
import '../../../../../core/utils/toast_helper.dart';
import '../../../../../data/models/instrument/instrument.dart';
import '../../../../../l10n/l10n.dart';
import '../../../../../shared/widgets/adaptive/app_dialog.dart';
import '../../../../instruments/data/catalog_import.dart';
import '../../../../instruments/data/catalog_selection.dart';
import '../../../../instruments/data/instrument_catalog.dart';
import '../../../../instruments/presentation/widgets/instrument_catalog_sheet.dart';

/// "Neues Instrument anlegen …" (choir: Stimme, general: Untergruppe), the
/// last part of every Stimme picker of a Werk.
String rdNewPartGroupLabel(BuildContext context) =>
    '${context.l10n.redesignImportNewGroupTitle(rdGroupKindOf(context))} …';

/// "Neues Instrument …": the same in a narrow part menu (a table column).
String rdNewPartGroupShortLabel(BuildContext context) =>
    '${context.l10n.rdWordsNewGroup(rdGroupKindOf(context))} …';

/// The name to look for from the file [fileName]: a known instrument
/// ("Alto Sax 2.pdf" → Altsaxophon), else what is left of the name without
/// the Werk ("Ave Verum - Euph.pdf" → Euph).
String? rdNewPartGroupSuggestion(String fileName, {String? workName, bool isChoir = false}) =>
    InstrumentMatcher.knownGroup(fileName, isChoir: isChoir) ??
    InstrumentMatcher.partTerm(fileName, workName: workName);

/// The catalog search for [suggestion]: as it is when the collection knows
/// it, else without a part number ("Violine 2" → Violine).
String? _catalogQuery(String? suggestion, {required bool choir}) {
  final s = suggestion?.trim() ?? '';
  if (s.isEmpty) return null;
  if (searchInstrumentCatalog(s, voicesOnly: choir).isNotEmpty) return s;
  final bare = s.replaceAll(RegExp(r'\s*(\d+|[IVX]+)\.?$'), '').trim();
  if (bare.isNotEmpty && searchInstrumentCatalog(bare, voicesOnly: choir).isNotEmpty) return bare;
  return s;
}

/// "Neues Instrument anlegen …" in a Stimme picker of a Werk. Orchestras
/// and choirs pick from the instrument collection (as in Verwaltung ›
/// Instrumente), its search filled in with [suggestion] and a sure match
/// already ticked; other groups (and people who may not manage groups)
/// type a name. A group of that name in [groups] is taken instead of a
/// second one. Returns the group the file goes to (the first one picked);
/// null on "Abbrechen", a failure is shown as a toast.
Future<Group?> rdCreatePartGroup(
  BuildContext context,
  WidgetRef ref, {
  required List<Group> groups,
  String? suggestion,
}) async {
  final kind = ref.read(currentTenantProvider)?.type ?? '';
  final role = ref.read(effectiveRoleProvider);
  if ((kind == 'orchestra' || kind == 'choir') && (role.isAdmin || role.isResponsible)) {
    return _fromCatalog(context, ref, kind: kind, groups: groups, suggestion: suggestion);
  }
  return _byName(context, ref, groups: groups, suggestion: suggestion);
}

Group? _sameName(List<Group> groups, String name) =>
    groups.where((g) => g.id != null && g.name.trim().toLowerCase() == name.trim().toLowerCase()).firstOrNull;

Future<Group?> _byName(BuildContext context, WidgetRef ref, {required List<Group> groups, String? suggestion}) async {
  // Bound before the first await (tenant switch safety).
  final notifier = ref.read(groupNotifierProvider.notifier);
  final kind = rdGroupKindOf(context);
  final l10n = context.l10n;
  final input = await showAppPrompt(
    context,
    title: l10n.redesignImportNewGroupTitle(kind),
    hint: l10n.instrumentsGroupPh,
    initialValue: suggestion,
    confirmText: l10n.commonCreate,
  );
  final name = input?.trim() ?? '';
  if (name.isEmpty || !context.mounted) return null;
  final same = _sameName(groups, name);
  if (same != null) return same;
  final created = await notifier.createGroup({'name': name, 'maingroup': false});
  if (created?.id == null) {
    if (context.mounted) ToastHelper.showError(context, l10n.rdWordsNewGroupFailed(kind, name));
    return null;
  }
  return created;
}

Future<Group?> _fromCatalog(
  BuildContext context,
  WidgetRef ref, {
  required String kind,
  required List<Group> groups,
  String? suggestion,
}) async {
  final l10n = context.l10n;
  final language = Localizations.localeOf(context).languageCode;
  // Bound before the first await (tenant switch safety).
  final tenantId = ref.read(currentTenantIdProvider);
  final repository = ref.read(groupRepositoryForTenantProvider(tenantId));
  bool isCurrent() => context.mounted && ref.read(currentTenantIdProvider) == tenantId;

  final all = ref.read(groupsProvider).valueOrNull ?? groups;
  final query = _catalogQuery(suggestion, choir: kind == 'choir');
  // A sure match ("Euphonium") is ticked already: one tap on "hinzufügen".
  final hit = query == null ? null : searchInstrumentCatalog(query, voicesOnly: kind == 'choir').firstOrNull;
  final sure = hit != null &&
      [hit.nameDe, hit.nameEn, ...hit.aliases].any((n) => normalizeCatalogName(n) == normalizeCatalogName(query!));
  final preset = sure ? draftFromInstrument(hit, languageCode: language) : null;
  final picked = await showInstrumentCatalogSheet(
    context,
    tenantType: kind,
    existingGroups: all,
    initialQuery: query,
    initialSelection: [if (preset != null && !all.any((g) => draftMatchesGroup(preset, g))) preset],
  );
  final drafts = picked?.drafts ?? const <CatalogGroupDraft>[];
  if (drafts.isEmpty || !isCurrent()) return null;
  try {
    await importCatalogGroups(repository, drafts, isCurrent: isCurrent);
  } on CatalogImportCancelled {
    return null;
  } catch (_) {
    if (context.mounted) ToastHelper.showError(context, l10n.catalogImportFailed);
    return null;
  } finally {
    ref.invalidate(groupsProvider);
    ref.invalidate(groupsMapProvider);
  }
  final now = await ref.read(groupsProvider.future);
  return now.where((g) => g.id != null && draftMatchesGroup(drafts.first, g)).firstOrNull ??
      _sameName(now, drafts.first.name);
}
