import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../../core/providers/files_providers.dart';
import '../../../core/providers/tenant_providers.dart';
import '../../../core/utils/error_message.dart';
import '../../../core/utils/person_matcher.dart';
import '../../../core/utils/toast_helper.dart';
import '../../../data/models/person/person.dart';
import '../../../data/models/tenant/tenant.dart';
import '../../../data/repositories/organisation_repository.dart';
import '../../../l10n/l10n.dart';

class PersonLinkMatch {
  PersonLinkMatch(this.match);
  final RankedMatch<Person> match;
  bool selected = true;
}

/// Group of a representative person and matching candidates across the org.
class PersonLinkGroup {
  PersonLinkGroup(this.representative, this.matches);
  final Person representative;
  final List<PersonLinkMatch> matches;
}

PersonLike _toPersonLike(Person p) => PersonLike(
      firstName: p.firstName,
      lastName: p.lastName,
      email: p.email,
      appId: p.appId,
      globalPersonId: p.globalPersonId,
      birthday: p.birthday,
    );

String linkReasonLabel(AppLocalizations l10n, String reason) => reason;

/// Canonical string key for an ignored link candidate pair.
String linkGroupKey(int a, int b) {
  final ids = ['$a', '$b']..sort();
  return ids.join('-');
}

/// Builds candidate link groups across organisation instances.
///
/// A suggestion pairs a person with people of other groups that are likely
/// the same human:
/// - the same account (`appId`) or the same e-mail address,
/// - the same name (spelling, umlauts and case ignored), even when the
///   birthdays differ (shown as such),
/// - or a very similar name that the birthday does not contradict.
///
/// People that are already linked form one cluster (`global_person_id`); a
/// suggestion only adds people from groups the cluster does not cover yet,
/// at most one per group, and never joins two different clusters.
List<PersonLinkGroup> buildPersonLinkGroups(
  List<Person> allPersons,
  Set<String> ignoredKeys,
) {
  final persons = allPersons.where((p) => p.id != null && p.tenantId != null).toList()
    // Already linked people first, so suggestions grow existing clusters.
    ..sort((a, b) {
      final la = (a.globalPersonId?.isNotEmpty ?? false) ? 0 : 1;
      final lb = (b.globalPersonId?.isNotEmpty ?? false) ? 0 : 1;
      return la.compareTo(lb);
    });
  String? gid(Person p) => (p.globalPersonId?.isNotEmpty ?? false) ? p.globalPersonId : null;
  final clusterTenants = <String, Set<int>>{};
  for (final p in persons) {
    if (gid(p) case final g?) clusterTenants.putIfAbsent(g, () => {}).add(p.tenantId!);
  }

  final seen = <int>{};
  final doneClusters = <String>{};
  final groups = <PersonLinkGroup>[];
  for (final rep in persons) {
    if (seen.contains(rep.id)) continue;
    final repGid = gid(rep);
    if (repGid != null && !doneClusters.add(repGid)) continue;
    final covered = repGid != null ? clusterTenants[repGid]! : {rep.tenantId!};

    final bestPerTenant = <int, RankedMatch<Person>>{};
    for (final c in persons) {
      if (seen.contains(c.id) || covered.contains(c.tenantId)) continue;
      final cGid = gid(c);
      if (cGid != null) continue; // already linked elsewhere
      final m = matchPersonForLink(rep, c);
      if (m == null) continue;
      final prev = bestPerTenant[c.tenantId!];
      if (prev == null || m.score > prev.score) bestPerTenant[c.tenantId!] = m;
    }
    if (bestPerTenant.isEmpty) continue;
    final matches = bestPerTenant.values.toList()..sort((a, b) => b.score.compareTo(a.score));
    if (ignoredKeys.contains(linkGroupKey(rep.id!, matches.first.candidate.id!))) continue;

    groups.add(PersonLinkGroup(rep, matches.map(PersonLinkMatch.new).toList()));
    seen.add(rep.id!);
    for (final m in matches) {
      seen.add(m.candidate.id!);
    }
  }
  return groups;
}

/// Whether [candidate] is likely the same human as [person], with a score
/// and the reason shown to the user; null otherwise.
RankedMatch<Person>? matchPersonForLink(Person person, Person candidate) {
  final appA = person.appId ?? '';
  final appB = candidate.appId ?? '';
  if (appA.isNotEmpty && appA == appB) {
    return RankedMatch(candidate: candidate, score: 1.0, reason: l10nWithoutContext.linkPersonsReasonSameAccount);
  }
  final sameName = normalizeName(person.firstName) == normalizeName(candidate.firstName) &&
      normalizeName(person.lastName) == normalizeName(candidate.lastName) &&
      normalizeName(person.lastName).isNotEmpty;
  if (sameName) {
    final bd = compareBirthdays(person.birthday, candidate.birthday);
    return switch (bd) {
      BirthdayCompare.match =>
        RankedMatch(candidate: candidate, score: 1.0, reason: MatchReason.sameBirthday),
      BirthdayCompare.mismatch => RankedMatch(
          candidate: candidate, score: 0.7, reason: l10nWithoutContext.linkPersonsReasonSameNameOtherBirthday),
      _ => RankedMatch(candidate: candidate, score: 0.95, reason: l10nWithoutContext.linkPersonsReasonSameName),
    };
  }
  final ranked = rankCandidates<Person>(
    _toPersonLike(person),
    [candidate],
    _toPersonLike,
    threshold: 0.85,
    prefixMode: false,
  );
  return ranked.firstOrNull;
}

/// Loading, linking, and ignoring suggestions for `RdLinkPersonsPage`.
mixin LinkPersonsLogic<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  static const _storageKey = 'link-persons-ignored';

  List<PersonLinkGroup> groups = [];
  List<Tenant> tenants = [];
  final Set<String> _ignoredKeys = {};
  bool loading = true;
  int linkedCount = 0;

  int? _loadedTenantId;
  int _loadRun = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  /// Loads the suggestions again, e.g. after a group switch.
  void reload() {
    setState(() {
      loading = true;
      groups = [];
      tenants = [];
      linkedCount = 0;
    });
    _load();
  }

  Future<void> _load() async {
    final run = ++_loadRun;
    final tenantId = ref.read(currentTenantIdProvider);
    final organisationSettingsRepo =
        ref.read(organisationSettingsRepositoryWithTenantProvider);
    final orgRepo = ref.read(organisationRepositoryProvider);
    try {
      try {
        final prefs = await SharedPreferences.getInstance();
        _ignoredKeys.addAll(prefs.getStringList(_storageKey) ?? const []);
      } catch (_) {}

      final org = await organisationSettingsRepo.getCurrentOrganisation();
      if (org?.id == null) return;
      final loadedTenants = await orgRepo.getInstancesOfOrganisation(org!.id!);
      final persons = await orgRepo.getAllPersonsFromOrganisation(loadedTenants);
      if (run != _loadRun) return;
      tenants = loadedTenants;
      groups = buildPersonLinkGroups(persons, _ignoredKeys);
      _loadedTenantId = tenantId;
    } catch (e) {
      if (mounted && run == _loadRun) {
        ToastHelper.showError(
          context,
          context.l10n.settingsFlutterLoadFailed(friendlyErrorMessage(e)),
        );
      }
    } finally {
      if (mounted && run == _loadRun) setState(() => loading = false);
    }
  }

  String tenantName(int? tenantId) =>
      tenants.where((t) => t.id == tenantId).firstOrNull?.shortName ??
      '${tenantId ?? ''}';

  String formatBirthday(String? birthday) {
    if (birthday == null || birthday.isEmpty) return '–';
    final d = DateTime.tryParse(birthday)?.toLocal();
    return d == null ? '–' : DateFormat(dateFmt()).format(d);
  }

  Future<void> link(PersonLinkGroup group) async {
    final selected =
        group.matches.where((m) => m.selected).map((m) => m.match.candidate).toList();
    if (selected.isEmpty) {
      ToastHelper.showWarning(context, context.l10n.linkPersonsSelectOne);
      return;
    }
    final all = [group.representative, ...selected];
    final ids = all.map((p) => p.id!).toList();
    final existingId = all
        .map((p) => p.globalPersonId)
        .firstWhere((id) => id?.isNotEmpty ?? false, orElse: () => null);
    final globalId = existingId ?? const Uuid().v4();
    if (_loadedTenantId == null ||
        ref.read(currentTenantIdProvider) != _loadedTenantId) {
      return;
    }
    try {
      await ref
          .read(organisationSettingsRepositoryWithTenantProvider)
          .setGlobalPersonId(ids, globalId);
      if (!mounted) return;
      setState(() {
        linkedCount += ids.length;
        groups.remove(group);
      });
      ToastHelper.showSuccess(context, context.l10n.linkPersonsLinked(ids.length));
    } catch (_) {
      if (mounted) ToastHelper.showError(context, context.l10n.linkPersonsFailed);
    }
  }

  Future<void> ignore(PersonLinkGroup group) async {
    _ignoredKeys.add(
      linkGroupKey(group.representative.id!, group.matches.first.match.candidate.id!),
    );
    setState(() => groups.remove(group));
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_storageKey, _ignoredKeys.toList());
    } catch (_) {}
  }
}
