import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/admin_providers.dart';
import '../../../../core/providers/attendance_type_providers.dart';
import '../../../../core/providers/group_providers.dart';
import '../../../../core/providers/organisation_providers.dart';
import '../../../../core/providers/parent_providers.dart';
import '../../../../core/providers/player_providers.dart';
import '../../../../core/providers/shift_providers.dart';
import '../../../../core/providers/tenant_providers.dart';
import '../../../../core/providers/viewer_providers.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/utils/async_value_utils.dart';
import '../../../../core/theme/design_theme.dart';
import '../../../../l10n/l10n.dart';
import '../../data/general_settings_helpers.dart' show holidayRegions;
import '../../data/left_players_actions.dart' show leftPlayersProvider;
import '../../data/manage_logic.dart';
import '../../../../core/logic/words.dart';
import '../../../../shared/widgets/components/desktop.dart' show rdSidebarBreakpoint;
import '../../../../shared/widgets/components/split_view.dart';
import '../widgets/manage/manage_entries.dart';
import '../widgets/manage/settings_sheets.dart' show RdListNote;
import '../../../../shared/widgets/components/components.dart';
import '../../../today/presentation/widgets/today_common.dart' show RdInfoCard;
import '../../../tenant_selection/presentation/widgets/delete_tenant_dialog.dart';

const _quickHubEntries = <RdManageEntry>[
  RdManageEntry.groups,
  RdManageEntry.attendanceTypes,
  RdManageEntry.statistics,
  RdManageEntry.announcements,
];

/// Entries already reachable from the top hub on phone (group & organisation
/// hero card + 2×2 quick tiles) and therefore omitted from the area lists
/// below. On wide screens see [_splitHiddenEntries].
const _phoneHubEntries = <RdManageEntry>[
  ..._quickHubEntries,
  RdManageEntry.general,
  RdManageEntry.organisation,
];

/// Entries the list leaves out on wide screens: name and organisation are
/// the group card of the overview (the "Übersicht" row on top leads there),
/// Auswertung and Mitteilungen have their own place in the app sidebar.
const _splitHiddenEntries = <RdManageEntry>[
  RdManageEntry.general,
  RdManageEntry.organisation,
  RdManageEntry.statistics,
  RdManageEntry.announcements,
];

/// Entries the list leaves out: [_splitHiddenEntries] next to a page,
/// [_phoneHubEntries] on the phone (they are in the hub on top). A
/// Verwaltung pushed from elsewhere ([RdManagePage.pushed]) has no
/// "Übersicht" row: there the list keeps every entry.
List<RdManageEntry> _hiddenEntries({required bool inSplit, bool pushed = false}) =>
    !inSplit ? _phoneHubEntries : (pushed ? const [] : _splitHiddenEntries);

/// Second line of a "Zuletzt geöffnet" row: what the entry is for; for an
/// entry that moved, where it is now ("Im Werke-Tab unter •••"). The
/// section name alone ("Auswertung und Mitteilungen" under "Mitteilungen")
/// says nothing new.
String _recentSubtitle(AppLocalizations l10n, RdManageEntry e, RdManageAccess access, String kind) {
  if (rdManageAreaOf(e, access) == null) return rdManagePlace(l10n, e, access);
  final hint = rdManageHint(l10n, e, access, kind: kind);
  return hint.isNotEmpty ? hint : rdManagePlace(l10n, e, access);
}

/// REDESIGN: Ich › Mein Orchester / Mein Chor / Meine Gruppe: only for
/// Dirigent and Verantwortliche. The group on top, a search that also finds
/// what moved into the tabs, four quick-access tiles, then the remaining
/// sections on one page. On wide screens this is the list on the left, with
/// "Übersicht" on top; the chosen page opens on the right ([RdManageSplit]).
/// The group and unused features move to the overview there; what the
/// overview or the app sidebar shows is left out ([_splitHiddenEntries]).
class RdManagePage extends ConsumerStatefulWidget {
  const RdManagePage({super.key, this.pushed = false});

  /// Wide screens: the Verwaltung was pushed from elsewhere (a picker, the
  /// Mitglieder •••, a person): the back link pops back there instead of
  /// leaving everything for "Mehr" (an open form below would be lost).
  final bool pushed;

  @override
  ConsumerState<RdManagePage> createState() => _RdManagePageState();
}

class _RdManagePageState extends ConsumerState<RdManagePage> {
  final _search = TextEditingController();
  final _focus = FocusNode();
  String _query = '';

  /// Wide screens: search and scroll position shared with the other
  /// Verwaltung routes (each builds its own list).
  bool _shared = false;
  ScrollController? _scroll;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_shared || RdSplitScope.of(context) == null) return;
    _shared = true;
    final memory = ref.read(rdManageListMemoryProvider);
    final scroll = ScrollController(initialScrollOffset: memory.offset);
    scroll.addListener(() => memory.offset = scroll.offset);
    _scroll = scroll;
    _query = _search.text = ref.read(rdManageQueryProvider);
  }

  @override
  void dispose() {
    _search.dispose();
    _focus.dispose();
    _scroll?.dispose();
    super.dispose();
  }

  void _setQuery(String value) {
    setState(() => _query = value);
    if (_shared) ref.read(rdManageQueryProvider.notifier).state = value;
  }

  void _clear() {
    _search.clear();
    _setQuery('');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final kind = ref.watch(rdGroupKindProvider);
    final access = ref.watch(rdManageAccessProvider);
    final searchable = rdManageSearchable(access);
    final areas = rdManageAreas(access);
    final split = RdSplitScope.of(context);
    if (split != null) {
      // Kept while any Verwaltung list is open.
      ref.watch(rdManageListMemoryProvider);
      // One search for every list (a list further down the stack shows the
      // same search when it is visible again).
      ref.listen<String>(rdManageQueryProvider, (_, next) {
        if (next == _query) return;
        _search.text = next;
        setState(() => _query = next);
      });
    }
    final recent = ref.watch(rdManageRecentProvider).where(searchable.contains).toList();
    final searching = _query.trim().isNotEmpty;
    final results = [
      for (final e in searchable)
        if (rdManageMatches(
          _query,
          rdManageTitle(l10n, e, kind: kind),
          rdManagePlace(l10n, e, access),
          rdManageHint(l10n, e, access, kind: kind),
          [rdManageFormerName(l10n, e) ?? '', ...rdManageKeywords(l10n, e)].join(' '),
        ))
          e,
    ];
    final unused = rdManageUnused(access);
    final hidden = _hiddenEntries(inSplit: split != null, pushed: widget.pushed);
    // The "Übersicht" row stands for these pages; their own row (search,
    // "Zuletzt geöffnet") is not highlighted as well.
    bool selectable(RdManageEntry e) => !hidden.contains(e);

    return RdPage(
      controller: _scroll,
      children: [
        if (widget.pushed)
          RdBackLink(label: l10n.commonBack, onTap: () => context.pop())
        else if (MediaQuery.sizeOf(context).width >= rdSidebarBreakpoint)
          // The sidebar leads here itself ("Verwaltung") and to "Mehr".
          const SizedBox(height: 44)
        else
          RdBackLink(
            label: rdBackLabel(context, fallback: l10n.redesignTabMe),
            // In the split, a section route sits on top of /verwaltung:
            // popping would land on the Verwaltung again instead of "Mehr".
            onTap: () => split == null && context.canPop() ? context.pop() : context.go(RedesignRoutes.me),
          ),
        const SizedBox(height: 4),
        Semantics(
          header: true,
          child: Text(l10n.rdWordsMyGroup(kind), style: RdType.largeTitle(p)),
        ),
        const SizedBox(height: 14),
        if (split == null) ...[
          const _GroupHero(),
          const SizedBox(height: 14),
        ] else if (!widget.pushed) ...[
          // Pushed from elsewhere, "‹ Zurück" leads back there instead.
          const _OverviewRow(),
          const SizedBox(height: 14),
        ],
        TextField(
          controller: _search,
          focusNode: _focus,
          onChanged: _setQuery,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: l10n.rdAdminSearch(kind),
            prefixIcon: Icon(Icons.search, color: p.text2),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    icon: Icon(Icons.close, color: p.text2),
                    tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                    onPressed: _clear,
                  ),
            filled: true,
            fillColor: p.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(p.buttonRadius),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(p.buttonRadius),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (searching) ...[
          if (results.isEmpty)
            RdInfoCard(icon: Icons.search_off, text: l10n.redesignManageNoMatch)
          else
            RdGroupedList(
              children: [
                for (final e in results)
                  _EntryRow(
                    entry: e,
                    subtitle: _searchSubtitle(l10n, access, e),
                    inSplit: split != null,
                    selectable: selectable(e),
                  ),
              ],
            ),
        ] else ...[
          if (_focus.hasFocus && recent.isNotEmpty) ...[
            RdGroupLabel(l10n.redesignManageRecent),
            RdGroupedList(
              children: [
                for (final e in recent)
                  _EntryRow(
                    entry: e,
                    subtitle: _recentSubtitle(l10n, e, access, kind),
                    inSplit: split != null,
                    selectable: selectable(e),
                  ),
              ],
            ),
            const SizedBox(height: 20),
          ],
          if (split == null) ...[
            _QuickHubGrid(access: access),
            const SizedBox(height: 20),
          ],
          for (final (i, area) in [
            for (final a in areas)
              if (rdManageEntries(access, area: a).any((e) => !hidden.contains(e))) a,
          ].indexed) ...[
            if (i > 0) const SizedBox(height: 20),
            RdGroupLabel(rdManageAreaName(l10n, area)),
            _AreaList(area: area, access: access, inSplit: split != null, pushed: widget.pushed),
          ],
          // On wide screens in the overview on the right.
          if (split == null && unused.isNotEmpty) ...[
            const SizedBox(height: 28),
            RdGroupLabel(l10n.rdAdminUnused),
            RdGroupedList(
              children: [
                for (final e in unused) _EntryRow(entry: e, subtitle: rdManageUnusedText(l10n, e)),
              ],
            ),
            RdListNote(l10n.rdAdminUnusedNote),
          ],
          // Admins delete the group from here too, not only from
          // "Meine Gruppen" › ••• (Matthias, 23.12.2026: hard to find).
          const _DeleteGroupRow(),
        ],
      ],
    );
  }

  /// Where the result is ("Mitglieder", "Im Werke-Tab unter •••"), plus
  /// the old name or the switch when only that matched ("früher
  /// „Gruppen“", "Auswertung · Saisonbeginn").
  String _searchSubtitle(AppLocalizations l10n, RdManageAccess access, RdManageEntry e) {
    final kind = ref.read(rdGroupKindProvider);
    final place = rdManagePlace(l10n, e, access);
    // Next to a page its section does not show it (on the overview or
    // under "Noch nicht genutzt"): say what it is for instead.
    final hint = rdManageHint(l10n, e, access, kind: kind);
    final elsewhere =
        RdSplitScope.of(context) != null &&
        (_hiddenEntries(inSplit: true, pushed: widget.pushed).contains(e) || rdManageUnused(access).contains(e));
    final shown = elsewhere && rdManageAreaOf(e, access) != null && hint.isNotEmpty ? hint : place;
    final title = rdManageTitle(l10n, e, kind: kind);
    if (rdManageMatches(_query, title, place, hint)) return shown;
    final former = rdManageFormerName(l10n, e);
    if (former != null && rdManageMatches(_query, title, place, former)) {
      return '$shown · ${l10n.rdAdminFormerly(former)}';
    }
    final keyword = rdManageKeywords(l10n, e).where((k) => rdManageMatches(_query, title, place, k)).firstOrNull;
    if (keyword == null) return shown;
    // Switches that came from the old page: "Auswertung · Schalter aus …".
    if (keyword == l10n.redesignManageGeneralTitle) return '$shown · ${l10n.rdAdminSwitchesFrom(keyword)}';
    return '$shown · $keyword';
  }


}

/// „Gruppe löschen“ at the very bottom of the Verwaltung, for admins of
/// the group only. Same safety dialog as on the group's details page.
class _DeleteGroupRow extends ConsumerWidget {
  const _DeleteGroupRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tenant = ref.watch(currentTenantProvider);
    if (tenant == null || !ref.watch(currentRoleProvider).isAdmin) return const SizedBox.shrink();
    final p = context.rd;
    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: RdGroupedList(
        children: [
          RdListRow(
            leading: RdRowIcon(Icons.delete_outline, color: p.absent, background: p.absentSoft),
            title: context.l10n.redesignTenantsDelete,
            titleColor: p.absent,
            showChevron: false,
            onTap: () => showDeleteTenantDialog(context, ref, tenant),
          ),
        ],
      ),
    );
  }
}

/// The group on top of the Verwaltung: logo letters, name, type, members,
/// short name, and the linked organisation underneath. The top row opens
/// "Name und Kürzel", the bottom row opens "Organisation".
class _GroupHero extends ConsumerWidget {
  const _GroupHero({this.inSplit = false});

  final bool inSplit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final tenant = ref.watch(currentTenantProvider);
    if (tenant == null) return const SizedBox.shrink();
    final name = tenant.longName.isNotEmpty ? tenant.longName : tenant.shortName;
    final members = ref.watch(playersProvider).valueOrNull?.length;
    final orgName = ref.watch(currentOrganisationProvider).valueOrNull?.name.trim();
    final hasOrg = orgName != null && orgName.isNotEmpty;
    final meta = [
      switch (tenant.type) {
        'choir' => l10n.registerTypeChoir,
        'general' => l10n.registerTypeGeneral,
        _ => l10n.registerTypeOrchestra,
      },
      if (members != null) l10n.rdAdminHeroMembers(members),
      if (tenant.shortName.isNotEmpty && tenant.shortName != name) tenant.shortName,
    ].join(' · ');

    return RdGroupedList(
      children: [
        MergeSemantics(
          child: Semantics(
            button: true,
            onTapHint: l10n.rdAdminName,
            child: InkWell(
              key: const Key('rd-manage-group-hero'),
              onTap: () => rdOpenManageEntry(context, ref, RdManageEntry.general, inSplit: inSplit),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    ExcludeSemantics(
                      child: RdInitials(
                        rdInitialsOf(tenant.shortName.isNotEmpty ? tenant.shortName : name),
                        size: 48,
                        square: true,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name, style: RdType.section(p), maxLines: 2, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 2),
                          Text(meta, style: RdType.meta(p, size: 13)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Tooltip(
                      message: l10n.rdAdminName,
                      child: ExcludeSemantics(
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(color: p.soft, shape: BoxShape.circle),
                          child: Icon(Icons.edit_outlined, size: 17, color: p.primary),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        MergeSemantics(
          child: Semantics(
            button: true,
            child: InkWell(
              key: const Key('rd-manage-group-hero-org'),
              onTap: () => rdOpenManageEntry(context, ref, RdManageEntry.organisation, inSplit: inSplit),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    ExcludeSemantics(child: Icon(Icons.apartment_outlined, size: 18, color: p.primary)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.settingsOrganisation,
                        style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500, color: p.text),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        hasOrg ? orgName : l10n.linkPersonsLink,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: hasOrg ? FontWeight.w600 : FontWeight.w500,
                          color: hasOrg ? p.text2 : p.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    ExcludeSemantics(child: Icon(Icons.chevron_right, size: 20, color: p.text2)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Wide screens: the first row of the list, the group with "Übersicht"
/// (not in a Verwaltung pushed from elsewhere, see [RdManagePage.pushed]).
/// Highlighted while the overview is open on the right (and on "Name und
/// Kürzel" and "Organisation", which its group card opens); a tap brings the
/// overview back from any page.
class _OverviewRow extends ConsumerWidget {
  const _OverviewRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final tenant = ref.watch(currentTenantProvider);
    final kind = ref.watch(rdGroupKindProvider);
    final name =
        tenant == null
            ? l10n.rdWordsMyGroup(kind)
            : (tenant.longName.isNotEmpty ? tenant.longName : tenant.shortName);
    final selectedId = RdSplitScope.of(context)?.selectedId;
    final selected =
        selectedId == null ||
        selectedId == RdManageEntry.general.index ||
        selectedId == RdManageEntry.organisation.index;
    return RdGroupedList(
      children: [
        RdListRow(
          key: const Key('rd-manage-overview-row'),
          leading: ExcludeSemantics(
            child: RdInitials(
              rdInitialsOf(tenant != null && tenant.shortName.isNotEmpty ? tenant.shortName : name),
              size: 34,
              square: true,
            ),
          ),
          title: name,
          subtitle: l10n.rdAdminOverview,
          showChevron: false,
          selected: selected,
          onTap: selectedId == null ? null : () => context.go(RedesignRoutes.manage),
        ),
      ],
    );
  }
}

/// The rows of one section with their hint and counts.
class _AreaList extends ConsumerWidget {
  const _AreaList({
    required this.area,
    required this.access,
    this.inSplit = false,
    this.pushed = false,
    this.excludeHub = true,
  });

  final RdManageArea area;
  final RdManageAccess access;
  final bool inSplit;

  /// See [RdManagePage.pushed].
  final bool pushed;

  /// Leaves out what the Verwaltung shows elsewhere ([_hiddenEntries]);
  /// the old section page shows every row.
  final bool excludeHub;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final entries = [
      for (final e in rdManageEntries(access, area: area))
        if (!excludeHub || !_hiddenEntries(inSplit: inSplit, pushed: pushed).contains(e)) e,
    ];
    if (entries.isEmpty) return const SizedBox.shrink();
    return RdGroupedList(
      children: [
        for (final e in entries)
          _EntryRow(
            entry: e,
            // Next to a page the list is a compact sidebar: title, count or
            // setting; the page itself explains what it is for.
            subtitle: inSplit ? null : rdManageHint(l10n, e, access, kind: ref.watch(rdGroupKindProvider)),
            counts: true,
            inSplit: inSplit,
          ),
      ],
    );
  }
}

/// 2×2 quick-access tile grid for the four most used group areas (phone).
class _QuickHubGrid extends ConsumerWidget {
  const _QuickHubGrid({required this.access});

  final RdManageAccess access;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unused = rdManageUnused(access);
    final entries = [
      for (final e in _quickHubEntries)
        if (rdManageVisible(e, access) && !unused.contains(e)) e,
    ];
    if (entries.isEmpty) return const SizedBox.shrink();

    final rows = <Widget>[];
    for (var i = 0; i < entries.length; i += 2) {
      final first = entries[i];
      final second = i + 1 < entries.length ? entries[i + 1] : null;
      if (i > 0) rows.add(const SizedBox(height: 10));
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _QuickHubTile(entry: first, access: access)),
              const SizedBox(width: 10),
              Expanded(
                child: second == null
                    ? const SizedBox.shrink()
                    : _QuickHubTile(entry: second, access: access),
              ),
            ],
          ),
        ),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
  }
}

class _QuickHubTile extends ConsumerWidget {
  const _QuickHubTile({required this.entry, required this.access});

  final RdManageEntry entry;
  final RdManageAccess access;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final kind = ref.watch(rdGroupKindProvider);
    final title = rdManageTitle(l10n, entry, kind: kind);
    final subtitle = switch (entry) {
      RdManageEntry.groups => () {
        final count = ref.watch(groupsProvider).valueOrNull?.length ?? 0;
        return count > 0 ? l10n.rdWordsGroupCount(kind, count) : rdManageHint(l10n, entry, access, kind: kind);
      }(),
      RdManageEntry.attendanceTypes => () {
        final count = ref.watch(attendanceTypesProvider).valueOrNull?.length ?? 0;
        return count > 0 ? l10n.rdAdminTypesCount(count) : rdManageHint(l10n, entry, access, kind: kind);
      }(),
      RdManageEntry.statistics => l10n.rdAdminQuickStatsHint,
      RdManageEntry.announcements => l10n.rdAdminQuickMessagesHint,
      _ => rdManageHint(l10n, entry, access, kind: kind),
    };
    return RdCard(
      padding: const EdgeInsets.all(14),
      onTap: () => rdOpenManageEntry(context, ref, entry),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          RdRowIcon(rdManageIcon(entry), color: p.primary, background: p.soft),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: p.text),
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: RdType.meta(p, size: 12),
            ),
          ],
        ],
      ),
    );
  }
}

/// The route `/ich/verwaltung` itself. Wide screens: the list on the left,
/// the overview on the right ([RdManageSplit]). Reached by `go` (sidebar,
/// Ich › Mein Orchester, a link) the list has "Übersicht" on top; pushed
/// from elsewhere it keeps "‹ Zurück" (see [RdManagePage.pushed]).
Widget rdManageRouteBuilder(BuildContext context, GoRouterState state) => rdUseSplit(context)
    ? RdManageSplit(pushed: !state.pageKey.value.startsWith('/'))
    : const RdManagePage();

/// REDESIGN: a page of the Verwaltung. On wide screens it opens on the
/// right of the Verwaltung list; one page key for all of them, so switching
/// pages keeps the list (its scroll position and search) as it is.
Page<void> rdManageRoutePage(BuildContext context, GoRouterState state, RdManageEntry entry, Widget page) {
  if (rdUseSplit(context)) {
    final reached = state.pageKey.value.startsWith('/');
    // Classify this page, not the top route: opening a detail must not
    // replace the sidebar destination underneath and discard its state.
    final sidebarEntry = entry == RdManageEntry.statistics || entry == RdManageEntry.announcements;
    if (reached && sidebarEntry) {
      return NoTransitionPage<void>(key: state.pageKey, child: page);
    }
    // Reached by `go` the page key is the matched path ("/ich/…"); a pushed
    // page (from a picker, Auswertung › person …) keeps its own unique key,
    // so it never meets a Verwaltung page with the same key in the stack.
    return NoTransitionPage<void>(
      key: reached ? const ValueKey('rd-manage-split') : state.pageKey,
      child: RdManageSplit(entry: entry, detail: page, pushed: !reached),
    );
  }
  return MaterialPage<void>(key: state.pageKey, child: page);
}

/// REDESIGN: the Verwaltung on wide screens, like the system settings of a
/// Mac: the list on the left with "Übersicht" on top, the chosen page on the
/// right (canvas "Beta: Desktop-UX"). Nothing chosen: an overview with the
/// group, the last opened entries and the features not used yet.
class RdManageSplit extends StatelessWidget {
  const RdManageSplit({super.key, this.entry, this.detail, this.pushed = false});

  /// The entry whose page is [detail] (highlighted in the list).
  final RdManageEntry? entry;

  /// null: nothing chosen yet (the overview).
  final Widget? detail;

  /// Pushed from elsewhere (see [RdManagePage.pushed]).
  final bool pushed;

  @override
  Widget build(BuildContext context) {
    final detail = this.detail;
    return RdSplitView(
      list: RdManagePage(pushed: pushed),
      // Own state per page (the Allgemein sections share one widget type).
      detail: detail == null ? null : KeyedSubtree(key: ValueKey('rd-manage-${entry?.name}'), child: detail),
      selectedId: detail == null ? null : entry?.index,
      emptyText: context.l10n.rdAdminPickHint,
      empty: const _ManageOverview(),
    );
  }
}

/// Scroll position of the Verwaltung list on wide screens. The overview and
/// every page are routes of their own, each with its own list; a new list
/// starts where the last one was scrolled to.
class RdManageListMemory {
  double offset = 0;
}

final rdManageListMemoryProvider = Provider.autoDispose<RdManageListMemory>((ref) => RdManageListMemory());

/// The search of the Verwaltung lists on wide screens: one search for all
/// of them, so a list shows what the user typed last wherever it was.
final rdManageQueryProvider = StateProvider.autoDispose<String>((ref) => '');

/// The right side of the Verwaltung on wide screens while no page is open.
class _ManageOverview extends ConsumerWidget {
  const _ManageOverview();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final access = ref.watch(rdManageAccessProvider);
    final kind = ref.watch(rdGroupKindProvider);
    final searchable = rdManageSearchable(access);
    final recent = ref.watch(rdManageRecentProvider).where(searchable.contains).take(5).toList();
    final unused = rdManageUnused(access);
    return RdPage(
      children: [
        const SizedBox(height: 44),
        // Only what the list next to it does not show: the group, the last
        // opened entries and the features not used yet. Instrumente and
        // Terminarten are rows with their count right there, Auswertung and
        // Mitteilungen sit in the app sidebar.
        const _GroupHero(inSplit: true),
        const SizedBox(height: 24),
        if (recent.isEmpty)
          RdInfoCard(icon: Icons.touch_app_outlined, text: l10n.rdAdminPickHint)
        else ...[
          RdGroupLabel(l10n.redesignManageRecent),
          RdGroupedList(
            children: [
              for (final e in recent)
                _EntryRow(entry: e, subtitle: _recentSubtitle(l10n, e, access, kind), inSplit: true),
            ],
          ),
        ],
        if (unused.isNotEmpty) ...[
          const SizedBox(height: 28),
          RdGroupLabel(l10n.rdAdminUnused),
          RdGroupedList(
            children: [
              for (final e in unused) _EntryRow(entry: e, subtitle: rdManageUnusedText(l10n, e), inSplit: true),
            ],
          ),
          RdListNote(l10n.rdAdminUnusedNote),
        ],
      ],
    );
  }
}

/// One section of the Verwaltung with its rows (only reached by an old
/// link; on wide screens such a link shows the overview).
class RdManageAreaPage extends ConsumerWidget {
  const RdManageAreaPage({super.key, required this.area});

  /// null for an unknown path segment.
  final RdManageArea? area;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final area = this.area;
    final access = ref.watch(rdManageAccessProvider);
    final empty = area == null || rdManageEntries(access, area: area).isEmpty;

    return RdPage(
      children: [
        RdBackLink(
          label: l10n.rdWordsMyGroup(ref.watch(rdGroupKindProvider)),
          onTap: () => context.canPop() ? context.pop() : context.go(RedesignRoutes.manage),
        ),
        const SizedBox(height: 4),
        if (area != null)
          Semantics(
            header: true,
            child: Text(rdManageAreaName(l10n, area), style: RdType.title(p)),
          ),
        const SizedBox(height: 18),
        if (empty)
          RdInfoCard(icon: Icons.info_outline, text: l10n.redesignManageNoMatch)
        else
          _AreaList(area: area, access: access, excludeHub: false),
      ],
    );
  }
}

/// A row that opens [entry]; with [counts] it shows how many the entry
/// holds (Register, Admins, Archiv …) or how it is set (Anmeldung An,
/// Feiertage Bundesland). Moved entries show ↗: they open in another tab or
/// page.
class _EntryRow extends ConsumerWidget {
  const _EntryRow({
    required this.entry,
    this.subtitle,
    this.counts = false,
    this.inSplit = false,
    this.selectable = true,
  });

  final RdManageEntry entry;
  final String? subtitle;
  final bool counts;

  /// false: highlighted elsewhere while its page is open (the "Übersicht"
  /// row stands for "Name und Kürzel" and "Organisation").
  final bool selectable;

  /// In the Verwaltung on wide screens: its pages open on the right.
  final bool inSplit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final warn = entry == RdManageEntry.missingAccounts;
    final count = !counts
        ? null
        : switch (entry) {
            RdManageEntry.groups => ref.watch(groupsProvider).valueOrNull?.length,
            RdManageEntry.missingAccounts => ref.watch(rdMissingAccountsProvider).length,
            RdManageEntry.archive => ref.watch(leftPlayersProvider).valueOrNull?.length,
            RdManageEntry.admins => ref.watch(adminsProvider).valueOrNull?.length,
            RdManageEntry.parents => ref.watch(parentsProvider).valueOrNull?.length,
            RdManageEntry.viewers => ref.watch(viewersProvider).valueOrNull?.length,
            RdManageEntry.attendanceTypes => ref.watch(attendanceTypesProvider).valueOrNull?.length,
            RdManageEntry.shiftPlans => ref.watch(shiftsProvider).valueOrNull?.length,
            _ => null,
          };
    final shown = count != null && count > 0;
    final moved = rdManageAreaOf(entry, ref.watch(rdManageAccessProvider)) == null;
    final split = RdSplitScope.of(context);
    return RdListRow(
      leading: RdRowIcon(rdManageIcon(entry)),
      title: rdManageTitle(l10n, entry, kind: ref.watch(rdGroupKindProvider)),
      subtitle: subtitle == null || subtitle!.isEmpty ? null : subtitle,
      value: shown && !warn ? '$count' : (counts ? _setting(ref, l10n) : null),
      trailing: shown && warn
          ? RdPill('$count', tone: RdTone.late)
          : moved
              ? Icon(Icons.north_east, size: 18, color: p.text2)
              : null,
      showChevron: !moved,
      // The page open on the right (list side of the split only).
      selected: selectable && split != null && !split.isDetail && split.selectedId == entry.index,
      onTap: () => rdOpenManageEntry(context, ref, entry, inSplit: inSplit),
    );
  }

  /// How a setting of the old "Allgemein" is set.
  String? _setting(WidgetRef ref, AppLocalizations l10n) {
    final t = ref.watch(currentTenantProvider);
    if (t == null) return null;
    return switch (entry) {
      // The link comes from the database (admins and Verantwortliche only).
      // TENANT: only once it belongs to the current group (rdLoadedValue).
      RdManageEntry.registration => switch (ref.watch(currentTenantRegisterIdProvider)) {
          final a when !rdHasLoadedValue(a) => null,
          final a => a.value != null ? l10n.rdAdminOn : l10n.rdAdminOff,
        },
      RdManageEntry.critical =>
        (t.criticalRules ?? const []).isEmpty ? null : l10n.rdAdminCriticalCount(t.criticalRules!.length),
      RdManageEntry.holidays => !t.showHolidays
          ? l10n.rdAdminOff
          // Switched on without a Bundesland nothing is highlighted: say so
          // instead of "An".
          : holidayRegions.where((r) => r.$1.isNotEmpty && r.$1 == t.region).map((r) => r.$2).firstOrNull ??
              l10n.rdTextNoRegion,
      _ => null,
    };
  }
}
