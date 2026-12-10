import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/providers/attendance_type_providers.dart';
import '../../../../core/providers/group_providers.dart';
import '../../../../core/providers/player_providers.dart' show archivedPlayersProvider, playersProvider;
import '../../../../core/providers/statistics_providers.dart';
import '../../../../core/providers/tenant_providers.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/services/certificate_service.dart' show isVorkursTenantName;
import '../../../../core/theme/design_theme.dart';
import '../../../../data/models/attendance/attendance.dart';
import '../../../../data/models/instrument/instrument.dart';
import '../../../../data/models/tenant/tenant.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/adaptive/adaptive.dart' show AppActionSheetAction, showAppActionSheet;
import '../../../export/presentation/export_logic.dart' show showExportModal;
import '../../data/providers/stats_providers.dart';
import '../../data/stats_logic.dart';
import '../../../../core/logic/words.dart';
import '../../../settings/presentation/widgets/manage/data_sheets.dart' show rdGenerateCertificates;
import '../widgets/stats_levels.dart';
import '../widgets/stats_widgets.dart';
import '../../../settings/presentation/pages/general_settings_page.dart' show RdTenantSettings, RdTenantSettingsBlock;
import '../../../today/presentation/widgets/today_common.dart' show RdInfoCard;
import '../../../../shared/widgets/components/components.dart';
import '../../../../shared/widgets/components/split_view.dart' show RdManageBackLink;

/// REDESIGN: Verwaltung › Auswertung: period dropdown, active filter chips and
/// Filter link on top, unified "•••" menu (Export, Zählweise, Struktur, Urkunden),
/// then the 4 levels Überblick (hero KPI + status split, Verlauf with 100%/50%/Ø
/// lines, "Fällt auf", Terminarten), Termine (direct inline sort link),
/// Instrumente (progress bars with Ø reference line, sparkline & delta), and
/// Personen (search, direct inline sort link, Structure/Age/Fields sheet).
/// Everything is counted one way ([rdComputeStats]).
class RdStatsPage extends ConsumerStatefulWidget {
  const RdStatsPage({super.key});

  @override
  ConsumerState<RdStatsPage> createState() => _RdStatsPageState();
}

enum _Level { overview, events, register, people }

class _RdStatsPageState extends ConsumerState<RdStatsPage> {
  /// At most this many bars; older Termine are left out of the chart.
  static const _maxBars = 20;

  _Level _level = _Level.overview;
  final _swipePos = ValueNotifier<double?>(null);
  final _scroll = ScrollController();
  final _search = TextEditingController();
  String _query = '';

  /// While pulled to refresh the shown numbers stay until the new ones are
  /// there; otherwise a reload (other group, other period) shows loading.
  bool _refreshing = false;

  /// Counts the refreshes: only the latest one ends [_refreshing], and
  /// another period or group ends it at once.
  int _refreshGen = 0;

  void _stopRefreshing() {
    _refreshing = false;
    _refreshGen++;
  }

  @override
  void initState() {
    super.initState();
    // The date range is shared with the old statistics page: apply the
    // chosen preset again (a custom range stays as it is).
    // On the same days it only reloads quietly, the numbers stay meanwhile.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final range = ref.read(rdStatsRangeProvider);
      if (range == RdStatsRange.custom) return;
      final now = DateTime.now();
      final current = ref.read(statisticsDateRangeProvider);
      final start = rdStatsRangeStart(range, now, seasonStart: ref.read(currentTenantProvider)?.seasonStart);
      if (DateUtils.isSameDay(current.start, start) && DateUtils.isSameDay(current.end, now)) {
        _refresh();
      } else {
        _setRange(range);
      }
    });
  }

  @override
  void dispose() {
    _swipePos.dispose();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _setRange(RdStatsRange range) {
    if (!mounted) return;
    _stopRefreshing();
    ref.read(rdStatsRangeProvider.notifier).state = range;
    final now = DateTime.now();
    final start = rdStatsRangeStart(range, now, seasonStart: ref.read(currentTenantProvider)?.seasonStart);
    ref.read(statisticsDateRangeProvider.notifier).setRange(start, now);
  }

  Future<void> _pickCustom() async {
    final current = ref.read(statisticsDateRangeProvider);
    final picked = await showRdStatsRangeSheet(context, DateTimeRange(start: current.start, end: current.end));
    if (picked == null || !mounted) return;
    _stopRefreshing();
    ref.read(rdStatsRangeProvider.notifier).state = RdStatsRange.custom;
    ref.read(statisticsDateRangeProvider.notifier).setRange(picked.start, picked.end);
  }

  String _rangeLabel(AppLocalizations l10n, RdStatsRange range, StatisticsDateRange dates, DateFormat shortDate) =>
      switch (range) {
        RdStatsRange.season => l10n.redesignStatsRangeSeason,
        RdStatsRange.threeMonths => l10n.redesignStatsRange3m,
        RdStatsRange.twelveMonths => l10n.redesignStatsRange12m,
        RdStatsRange.custom => '${shortDate.format(dates.start)} – ${shortDate.format(dates.end)}',
      };

  Future<void> _pickRange(BuildContext context, RdStatsRange current) async {
    final l10n = context.l10n;
    final picked = await showAppActionSheet<RdStatsRange>(
      context,
      title: l10n.rdStatsRangeSelectTitle,
      actions: [
        for (final r in RdStatsRange.values)
          AppActionSheetAction(
            value: r,
            icon: r == current ? Icons.check : null,
            label: switch (r) {
              RdStatsRange.season => l10n.redesignStatsRangeSeason,
              RdStatsRange.threeMonths => l10n.redesignStatsRange3m,
              RdStatsRange.twelveMonths => l10n.redesignStatsRange12m,
              RdStatsRange.custom => l10n.rdStatsRangeCustom,
            },
          ),
      ],
    );
    if (picked == null || !mounted) return;
    if (picked == RdStatsRange.custom) {
      await _pickCustom();
    } else {
      _setRange(picked);
    }
  }

  Future<void> _pickEventSort(BuildContext context) async {
    final l10n = context.l10n;
    final current = ref.read(rdStatsEventSortProvider);
    final choice = await showAppActionSheet<RdStatsEventSort>(
      context,
      title: l10n.redesignWorksSort,
      actions: [
        for (final s in RdStatsEventSort.values)
          AppActionSheetAction(value: s, icon: s == current ? Icons.check : null, label: rdStatsSortLabel(l10n, s)),
      ],
    );
    if (choice != null && mounted) ref.read(rdStatsEventSortProvider.notifier).state = choice;
  }

  Future<void> _pickPersonSort(BuildContext context) async {
    final l10n = context.l10n;
    final current = ref.read(rdStatsPersonSortProvider);
    final choice = await showAppActionSheet<RdStatsPersonSort>(
      context,
      title: l10n.redesignWorksSort,
      actions: [
        for (final s in RdStatsPersonSort.values)
          AppActionSheetAction(
            value: s,
            icon: s == current ? Icons.check : null,
            label: rdStatsPersonSortLabel(l10n, s),
          ),
      ],
    );
    if (choice != null && mounted) ref.read(rdStatsPersonSortProvider.notifier).state = choice;
  }

  Future<void> _openMoreMenu(BuildContext context, Tenant? tenant, RdStatsFilter filter) async {
    final l10n = context.l10n;
    final hasCertificates = isVorkursTenantName(tenant?.shortName, tenant?.longName);
    final action = await showAppActionSheet<String>(
      context,
      actions: [
        AppActionSheetAction(value: 'export', icon: Icons.download_outlined, label: l10n.settingsExport),
        AppActionSheetAction(value: 'counting', icon: Icons.tune, label: l10n.rdAdminCounting),
        AppActionSheetAction(value: 'structure', icon: Icons.pie_chart_outline, label: l10n.rdStatsStructure),
        if (hasCertificates)
          AppActionSheetAction(
            value: 'certificates',
            icon: Icons.workspace_premium_outlined,
            label: l10n.rdAdminCertificates,
          ),
      ],
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case 'export':
        await showExportModal(context);
      case 'counting':
        await showRdSheet<void>(
          context,
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RdSheetTitle(l10n.rdAdminCounting),
                const RdTenantSettingsBlock(sections: [RdTenantSettings.counting]),
                const SizedBox(height: 12),
                const RdStatsCountedTypes(),
              ],
            ),
          ),
        );
      case 'structure':
        await showRdStatsStructureSheet(context, filter: filter);
      case 'certificates':
        await rdGenerateCertificates(context, ref);
    }
  }

  Future<void> _refresh() async {
    final gen = ++_refreshGen;
    setState(() => _refreshing = true);
    ref.invalidate(filteredAttendancesForStatsProvider);
    ref.invalidate(activePlayersForStatsProvider);
    ref.invalidate(rdStatsPreviousDataProvider);
    // Mitglieder and Zusatzfelder (the Personen level) count these.
    ref.invalidate(playersProvider);
    ref.invalidate(archivedPlayersProvider);
    Future<void> done(Future<Object?> f) => f.then((_) {}, onError: (Object _) {});
    try {
      await Future.wait([
        done(ref.read(allPersonAttendancesForStatsProvider.future)),
        done(ref.read(activePlayersForStatsProvider.future)),
        done(ref.read(rdStatsPreviousDataProvider.future)),
        done(ref.read(playersProvider.future)),
        done(ref.read(archivedPlayersProvider.future)),
      ]);
    } finally {
      if (mounted && gen == _refreshGen) setState(() => _refreshing = false);
    }
  }

  void _setFilter(RdStatsFilter next) => ref.read(rdStatsFilterProvider.notifier).state = next;

  void _setLevel(_Level level, {bool scrollToTop = false}) {
    setState(() => _level = level);
    if (scrollToTop && _scroll.hasClients && _scroll.offset > 0) {
      _scroll.jumpTo(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final groupKind = ref.watch(rdGroupKindProvider);
    final range = ref.watch(rdStatsRangeProvider);
    // A new Saisonbeginn (changed below) moves the range "Saison".
    ref.listen(currentTenantProvider.select((t) => t?.seasonStart), (before, now) {
      if (before != now && ref.read(rdStatsRangeProvider) == RdStatsRange.season) _setRange(RdStatsRange.season);
    });
    final attendancesAsync = ref.watch(filteredAttendancesForStatsProvider);
    final rowsAsync = ref.watch(allPersonAttendancesForStatsProvider);
    final result = ref.watch(rdStatsResultProvider);
    final filter = ref.watch(rdStatsFilterProvider);
    // Another group shows loading, not the numbers kept while refreshing.
    ref.listen(currentTenantIdProvider, (before, now) {
      if (before != now) {
        _stopRefreshing();
        if (_query.isNotEmpty) {
          _search.clear();
          setState(() => _query = '');
        }
      }
    });
    final tenantId = ref.watch(currentTenantIdProvider);
    final types = rdStatsTypesOf(ref.watch(attendanceTypesProvider), tenantId);
    final groups = rdStatsGroupsOf(ref.watch(groupsProvider), tenantId);
    final tenant = ref.watch(currentTenantProvider);
    final dates = ref.watch(statisticsDateRangeProvider);
    // Watched on every level, so a refresh can wait for it.
    final previous = ref.watch(rdStatsPreviousResultProvider);
    // Riverpod keeps the old values while reloading, also those of the group
    // before: only a pull to refresh shows them meanwhile.
    bool waiting(AsyncValue<Object?> a) => a.isLoading && (!a.hasValue || !_refreshing);
    final loading =
        waiting(attendancesAsync) || ((attendancesAsync.valueOrNull?.isNotEmpty ?? false) && waiting(rowsAsync));
    final shortDate = DateFormat(dateFmt(DateFmtKind.short));

    return RdPage(
      controller: _scroll,
      onRefresh: _refresh,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: RdManageBackLink(
            label: l10n.rdWordsMyGroup(groupKind),
            onTap: () => context.canPop() ? context.pop() : context.go(RedesignRoutes.manage),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Semantics(header: true, child: Text(l10n.redesignStatsTitle, style: RdType.largeTitle(p))),
            ),
            RdCircleButton(
              key: const Key('rd-stats-more'),
              icon: Icons.more_horiz,
              label: l10n.redesignManageListMore,
              onPressed: () => _openMoreMenu(context, tenant, filter),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Calm single control row: light neutral period dropdown + active filter chips + Filter link.
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _RangeDropdownPill(
                    key: const Key('rd-stats-range'),
                    label: _rangeLabel(l10n, range, dates, shortDate),
                    onTap: () => _pickRange(context, range),
                  ),
                  if (filter.count > 0) ..._buildFilterChipWidgets(context, filter, types, groups),
                ],
              ),
            ),
            const SizedBox(width: 6),
            RdFilterLink(
              key: const Key('rd-stats-filter'),
              label: filter.count > 0 ? '${l10n.redesignWorksFilter} · ${filter.count}' : l10n.redesignWorksFilter,
              onTap: () => showRdStatsFilterSheet(context, types: types, groups: groups),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ValueListenableBuilder<double?>(
          valueListenable: _swipePos,
          builder:
              (context, pos, _) => RdSegmented<_Level>(
                values: _Level.values,
                selected: _level,
                position: pos,
                semanticLabel: l10n.rdStatsTabsLabel,
                labelOf:
                    (level) => switch (level) {
                      _Level.overview => l10n.rdStatsTabOverview,
                      _Level.events => l10n.rdStatsTabEvents,
                      _Level.register => l10n.rdWordsGroups(groupKind),
                      _Level.people => l10n.rdStatsTabPeople,
                    },
                onChanged: _setLevel,
              ),
        ),
        const SizedBox(height: 14),
        RdSwipeSwitch<_Level>(
          values: _Level.values,
          selected: _level,
          onChanged: _setLevel,
          onDrag: (pos) => _swipePos.value = pos,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (loading)
                RdInfoCard(text: l10n.redesignTodayLoading, loading: true)
              else if (attendancesAsync.hasError)
                RdInfoCard(
                  text: l10n.redesignTodayLoadFailed,
                  icon: Icons.cloud_off_outlined,
                  action: RdOutlineButton(
                    label: l10n.redesignCommonRetry,
                    onPressed: () => ref.invalidate(filteredAttendancesForStatsProvider),
                  ),
                )
              else if (result.events.isEmpty)
                RdCard(child: Text(l10n.redesignStatsEmpty, style: RdType.body(p)))
              else
                ...switch (_level) {
                  _Level.overview => _overview(context, result, previous, filter, types, groups),
                  _Level.events => _events(context, result, groups),
                  _Level.register => _register(context, result, previous, filter),
                  _Level.people => _people(context, result, groups, filter),
                },
              if (_level == _Level.people && !loading && !attendancesAsync.hasError && result.events.isEmpty) ...[
                const SizedBox(height: 16),
                RdStatsStructureRow(filter: filter),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// Überblick: hero KPI + status split, Verlauf chart, "Fällt auf", and
  /// Terminarten (a tap narrows the filter).
  List<Widget> _overview(
    BuildContext context,
    RdStatsResult result,
    RdStatsResult? previous,
    RdStatsFilter filter,
    List<AttendanceType> types,
    List<Group> groups,
  ) {
    final p = context.rd;
    final l10n = context.l10n;
    final players = rdStatsPeopleOf(ref.watch(activePlayersForStatsProvider), ref.watch(currentTenantIdProvider));
    final active =
        filter.groupIds.isEmpty
            ? players.length
            : players.where((pl) => filter.groupIds.contains(pl.instrument)).length;
    final bars =
        result.events.length > _maxBars ? result.events.sublist(result.events.length - _maxBars) : result.events;
    final byType = rdStatsByType(result.events);
    // "Fällt auf": a Register shows its people, the people below 50 % the
    // Personen level, weakest first.
    void onGroup(Group g) {
      _setFilter(filter.withGroups({g.id!}));
      _setLevel(_Level.people, scrollToTop: true);
    }

    void onLow() {
      ref.read(rdStatsPersonSortProvider.notifier).state = RdStatsPersonSort.fewest;
      _setLevel(_Level.people, scrollToTop: true);
    }
    return [
      RdStatsHeroCard(
        average: result.average,
        delta: previous == null ? null : result.average - previous.average,
        eventCount: result.events.length,
        activeCount: active,
        counts: result.counts,
      ),
      const SizedBox(height: 12),
      RdCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 2,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(l10n.redesignStatsPerEvent, style: RdType.section(p)),
                RdTextLink(label: l10n.redesignTodayAllEvents, onTap: () => _setLevel(_Level.events)),
              ],
            ),
            Text(l10n.rdStatsBarsHint(bars.length), style: RdType.meta(p, size: 13)),
            const SizedBox(height: 14),
            RdStatsBars(
              events: bars,
              average: result.average,
              onTap: (e) => showRdStatsEventSheet(context, e, groups),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      RdStatsNotable(result: result, previous: previous, groups: groups, onGroup: onGroup, onLow: onLow),
      if (byType.length > 1) ...[
        const SizedBox(height: 12),
        RdCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.rdStatsByType, style: RdType.section(p)),
              Text(l10n.rdStatsByTypeHint, style: RdType.meta(p, size: 13)),
              const SizedBox(height: 10),
              for (final t in byType)
                RdStatsGroupRow(
                  name: t.type.name,
                  meta: l10n.rdStatsEvents(t.events),
                  percent: t.average,
                  onTap: () => _setFilter(rdStatsFilterWithTypes(filter, {t.type.id!}, types)),
                ),
            ],
          ),
        ),
      ],
    ];
  }

  /// Termine: every Termin of the period in the chosen order; by date with
  /// month headings.
  List<Widget> _events(BuildContext context, RdStatsResult result, List<Group> groups) {
    final p = context.rd;
    final l10n = context.l10n;
    final sort = ref.watch(rdStatsEventSortProvider);
    final events = rdSortStatsEvents(result.events, sort);
    final byDate = sort == RdStatsEventSort.newest || sort == RdStatsEventSort.oldest;
    Widget row(RdStatsEvent e) => RdStatsEventRow(
      key: ValueKey('rd-stats-event-${e.attendance.id}'),
      event: e,
      withDate: !byDate,
      onTap: () => showRdStatsEventSheet(context, e, groups),
    );
    final children = <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 2, 10),
        child: Wrap(
          spacing: 8,
          runSpacing: 4,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(l10n.rdStatsEvents(events.length), style: RdType.meta(p, size: 13.5)),
            _SortLink(
              key: const Key('rd-stats-event-sort'),
              label: rdStatsSortLabel(l10n, sort),
              onTap: () => _pickEventSort(context),
            ),
          ],
        ),
      ),
    ];
    List<Widget> list() {
      if (!byDate) return [RdGroupedList(children: [for (final e in events) row(e)])];
      final now = DateTime.now();
      final months = <DateTime, List<RdStatsEvent>>{};
      for (final e in events) {
        months.putIfAbsent(DateTime(e.date.year, e.date.month), () => []).add(e);
      }
      return [
        for (final (i, entry) in months.entries.indexed) ...[
          if (i > 0) const SizedBox(height: 14),
          RdGroupLabel(
            DateFormat(entry.key.year == now.year ? 'MMMM' : 'MMMM y', currentIntlLocale()).format(entry.key),
          ),
          RdGroupedList(children: [for (final e in entry.value) row(e)]),
        ],
      ];
    }

    children.add(
      _ByWidth(
        wide: () => RdStatsEventsTable(
          events: events,
          groups: groups,
          sort: sort,
          onSort: (s) => ref.read(rdStatsEventSortProvider.notifier).state = s,
        ),
        narrow: list,
      ),
    );
    return children;
  }

  /// Register: each Register with people, curve per month, quote + delta, and
  /// a progress bar with the orchestra average reference line; a tap shows its
  /// people.
  List<Widget> _register(
    BuildContext context,
    RdStatsResult result,
    RdStatsResult? previous,
    RdStatsFilter filter,
  ) {
    final p = context.rd;
    final l10n = context.l10n;
    if (result.groups.isEmpty) return [RdCard(child: Text(l10n.redesignStatsEmpty, style: RdType.body(p)))];
    final prevById = {
      if (previous != null)
        for (final g in previous.groups)
          if (g.group.id != null) g.group.id!: g.percent,
    };
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
        child: Wrap(
          spacing: 12,
          runSpacing: 4,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(l10n.rdStatsGroupHint(ref.watch(rdGroupKindProvider)), style: RdType.meta(p, size: 13)),
            if (result.groups.length > 1)
              Text(
                l10n.rdStatsAvgLine(rdPercent(result.average)),
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.text2),
              ),
          ],
        ),
      ),
      RdGroupedList(
        children: [
          for (final g in result.groups)
            RdStatsRegisterRow(
              key: ValueKey('rd-stats-register-${g.group.id}'),
              group: g,
              average: result.groups.length > 1 ? result.average : null,
              delta: prevById[g.group.id] == null ? null : g.percent - prevById[g.group.id]!,
              onTap: () {
                _setFilter(filter.withGroups({g.group.id!}));
                _setLevel(_Level.people, scrollToTop: true);
              },
            ),
        ],
      ),
    ];
  }

  /// Personen: search, sort link, active persons with counted Termine, and
  /// compact entry card for structure, age, extra fields & organisation.
  List<Widget> _people(
    BuildContext context,
    RdStatsResult result,
    List<Group> groups,
    RdStatsFilter filter,
  ) {
    final p = context.rd;
    final l10n = context.l10n;
    final sort = ref.watch(rdStatsPersonSortProvider);
    final allPeople = rdSortStatsPeople(result.people, sort);
    final groupById = {for (final g in groups) if (g.id != null) g.id!: g};
    final groupName = {for (final g in groups) if (g.id != null) g.id!: g.name};
    final needle = _query.trim().toLowerCase();
    final people = needle.isEmpty
        ? allPeople
        : [
            for (final person in allPeople)
              if (rdPersonName(person.person).toLowerCase().contains(needle) ||
                  (groupById[person.person.instrument]?.name.toLowerCase().contains(needle) ?? false) ||
                  (groupById[person.person.instrument]?.categoryData?.name.toLowerCase().contains(needle) ?? false))
                person,
          ];
    return [
      TextField(
        key: const Key('rd-stats-person-search'),
        controller: _search,
        onChanged: (v) => setState(() => _query = v),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: l10n.redesignMembersSearch(ref.watch(rdGroupKindProvider)),
          prefixIcon: Icon(Icons.search, color: p.text2),
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
                  icon: Icon(Icons.close, color: p.text2),
                  tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                  onPressed: () => setState(() {
                    _search.clear();
                    _query = '';
                  }),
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
      const SizedBox(height: 10),
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 2, 10),
        child: Wrap(
          spacing: 8,
          runSpacing: 4,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(l10n.commonPersons(people.length), style: RdType.meta(p, size: 13.5)),
            _SortLink(
              key: const Key('rd-stats-person-sort'),
              label: rdStatsPersonSortLabel(l10n, sort),
              onTap: () => _pickPersonSort(context),
            ),
          ],
        ),
      ),
      if (people.isEmpty && needle.isNotEmpty)
        RdCard(child: Text(l10n.rdStatsSearchEmpty, style: RdType.body(p)))
      else
        _ByWidth(
          wide: () => RdStatsPeopleTable(
            result: result,
            people: people,
            groups: groups,
            sort: sort,
            onSort: (s) => ref.read(rdStatsPersonSortProvider.notifier).state = s,
          ),
          narrow: () => [
            RdGroupedList(
              children: [
                for (final person in people)
                  RdStatsPersonRow(
                    key: ValueKey('rd-stats-person-${person.person.id}'),
                    person: person,
                    groupName: groupName,
                    onTap: () => showRdStatsPersonSheet(context, result, person, groups),
                  ),
              ],
            ),
          ],
        ),
      const SizedBox(height: 16),
      RdStatsStructureRow(filter: filter),
    ];
  }
  List<Widget> _buildFilterChipWidgets(
    BuildContext context,
    RdStatsFilter filter,
    List<AttendanceType> types,
    List<Group> groups,
  ) {
    final l10n = context.l10n;
    Widget chip(String label, VoidCallback onRemove) => RdRemovableChip(
      label: label.isEmpty ? l10n.rdStatsFilterTypes : label,
      semanticLabel: l10n.rdStatsFilterRemove(label.isEmpty ? l10n.rdStatsFilterTypes : label),
      onRemove: onRemove,
    );
    return [
      if (filter.typeIds != null)
        chip(
          [
            for (final t in types)
              if (filter.typeIds!.contains(t.id)) t.name,
          ].join(', '),
          () => _setFilter(filter.withTypes(null)),
        ),
      for (final g in groups)
        if (filter.groupIds.contains(g.id)) chip(g.name, () => _setFilter(filter.toggleGroup(g.id!))),
    ];
  }
}

/// Light neutral period selector pill ("📅 Saison ▾").
class _RangeDropdownPill extends StatelessWidget {
  const _RangeDropdownPill({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    return Semantics(
      button: true,
      label: '${l10n.rdStatsRangeSelectTitle}: $label',
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: p.surface,
        shape: StadiumBorder(side: BorderSide(color: p.line)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 38),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.calendar_today_outlined, size: 14, color: p.text2),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: p.text),
                    ),
                  ),
                  const SizedBox(width: 3),
                  Icon(Icons.keyboard_arrow_down, size: 16, color: p.text2),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Calm inline sort dropdown link ("↕ Neueste zuerst ▾") used on the Termine
/// and Personen tabs instead of a second competing pill bar.
class _SortLink extends StatelessWidget {
  const _SortLink({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    return Semantics(
      button: true,
      label: '${l10n.redesignWorksSort}: $label',
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 36),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.swap_vert, size: 16, color: p.primary),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: p.primary),
                  ),
                ),
                const SizedBox(width: 2),
                Icon(Icons.keyboard_arrow_down, size: 16, color: p.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The table when the content is wide enough for it (Mac, tablet), else the
/// list. The width the page really has counts, after the sidebar and the
/// padding.
class _ByWidth extends StatelessWidget {
  const _ByWidth({required this.wide, required this.narrow});

  final Widget Function() wide;
  final List<Widget> Function() narrow;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, c) => c.maxWidth >= rdStatsTableWidth
            ? wide()
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: narrow()),
      );
}
