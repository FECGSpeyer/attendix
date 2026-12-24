import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/providers/person_detail_providers.dart'
    show
        personAttendanceStatsProvider,
        personAttendanceStatsRowsProvider,
        personHistoryProvider,
        personProvider,
        upcomingAttendancesProvider;
import '../../../../core/providers/player_providers.dart';
import '../../../../core/providers/realtime_providers.dart';
import '../../../../core/providers/tenant_providers.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/design_theme.dart';
import '../../../../core/utils/demo_guard.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/adaptive/adaptive.dart' show showAppConfirm;
import '../../../attendance/data/providers/events_providers.dart' show rdEventSectionTitle, rdGroupEvents;
import '../../person_history_helpers.dart'
    show
        HistoryFilter,
        HistorySeason,
        filterHistory,
        historyDateOf,
        historyEntryBody,
        historyEntryTitle,
        historyFilterOf,
        historyWithoutEntry,
        showOldHistoryNote,
        splitHistoryBySeason;
import '../../person_stats.dart' show computePersonAttendanceStats, seasonStartDay;
import '../../../settings/presentation/widgets/manage/settings_sheets.dart' show showRdChoiceSheet;
import '../../../../shared/widgets/components/components.dart';
import '../../../today/presentation/widgets/today_common.dart' show RdInfoCard, rdOwnStatusPill;

/// "Verlauf" of a person (from "Alle Termine ansehen"): "Kommend |
/// Vergangen · 92 %" like the Termine page, both lists by month. "Vergangen"
/// shows the current season with a chip per status; "Frühere Saisons
/// zeigen" adds every earlier season with its own rate and "Dabei seit …".
/// Same data, rights and delete as the old "Historie" accordion.
class RdPersonHistoryPage extends ConsumerStatefulWidget {
  const RdPersonHistoryPage({super.key, required this.personId});

  final int personId;

  @override
  ConsumerState<RdPersonHistoryPage> createState() => _RdPersonHistoryPageState();
}

/// Status of an attendance as a pill ("Anwesend" green, "Entschuldigt" /
/// "Verspätet" yellow, "Abwesend" red).
RdPill rdHistoryStatusPill(AppLocalizations l10n, int status) {
  return switch (AttendanceStatus.fromValue(status)) {
    AttendanceStatus.present => RdPill(l10n.redesignHistoryPresent, tone: RdTone.present, icon: Icons.check),
    AttendanceStatus.excused => RdPill(l10n.redesignStatusExcused, tone: RdTone.excused),
    AttendanceStatus.late => RdPill(l10n.redesignStatusLate, tone: RdTone.late),
    AttendanceStatus.lateExcused => RdPill(l10n.redesignStatusLater, tone: RdTone.late),
    AttendanceStatus.absent => RdPill(l10n.redesignStatusAbsent, tone: RdTone.absent),
    AttendanceStatus.neutral => RdPill(l10n.redesignHistoryNeutral),
  };
}

/// Row of a person's own history entry (paused, note changed, archived,
/// talked to, …): date tile, title and text; a changed note opens the old
/// note. Used by the Verlauf and the "Historie" of the person page.
Widget rdPersonHistoryEntryRow(BuildContext context, Map<String, dynamic> item, {Widget? trailing}) {
  final date = historyDateOf(item);
  final type = item['type'] as int?;
  final text = item['text']?.toString() ?? '';
  final month = date == null ? '' : DateFormat.yMMM(currentIntlLocale()).format(date);
  final heading = date == null ? '' : historyEntryTitle(type, date);
  final body = historyEntryBody(type, text);
  final title = heading.isNotEmpty ? heading : (body.isNotEmpty ? body : month);
  return RdListRow(
    leading: RdDateTile(
      weekday: date == null ? '' : DateFormat.E(currentIntlLocale()).format(date).replaceAll('.', ''),
      day: date == null ? '–' : '${date.day}',
    ),
    title: title,
    subtitle: heading.isNotEmpty ? body : (body.isNotEmpty ? month : null),
    showChevron: false,
    trailing: trailing,
    // Ionic onHisItemClicked: the old note of a NOTES entry.
    onTap: type == PlayerHistoryType.notes.value && date != null
        ? () => showOldHistoryNote(context, date, text)
        : null,
  );
}

int _intOf(Object? v) => v is int ? v : int.tryParse('${v ?? ''}') ?? 0;

class _RdPersonHistoryPageState extends ConsumerState<RdPersonHistoryPage> {
  int get _id => widget.personId;

  /// "Vergangen" instead of "Kommend"; null until chosen: "Kommend" like
  /// Termine, "Vergangen" for archived persons (they have nothing coming).
  bool? _pastChoice;
  HistoryFilter _filter = HistoryFilter.all;
  bool _showEarlier = false;

  /// Earlier seasons tapped open (or closed, when open by default), by start.
  final _openSeasons = <DateTime>{};

  /// Thumb position of the segmented control while swiping.
  final _swipePos = ValueNotifier<double?>(null);

  @override
  void dispose() {
    _swipePos.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final id = _id;
    final async = ref.watch(personProvider(id));
    final person = async.valueOrNull;
    // Same rights as the history of the old person page.
    final role = ref.watch(currentRoleProvider);
    final hasLeft = person?.left != null;
    final canEdit = (role.isAdmin || role.isResponsible) && !hasLeft;
    // A Termin opens for the roles that may open it (like the Termin list).
    final canOpenTermin = role.canAddAttendance;
    final name = person == null ? '' : '${person.firstName} ${person.lastName}'.trim();

    return RdPage(
      onRefresh: () async {
        ref.invalidate(personProvider(id));
        ref.invalidate(personHistoryProvider(id));
        ref.invalidate(personAttendanceStatsProvider(id));
        ref.invalidate(personAttendanceStatsRowsProvider(id));
        ref.invalidate(upcomingAttendancesProvider(id));
      },
      children: [
        RdBackLink(
          label: name.isEmpty ? l10n.redesignTabMembers : name,
          onTap: () => context.canPop() ? context.pop() : context.go(RedesignRoutes.person(id)),
        ),
        const SizedBox(height: 4),
        Semantics(header: true, child: Text(l10n.redesignPersonHistory, style: RdType.title(p))),
        const SizedBox(height: 12),
        if (person == null)
          // Same states as the person page: loading, failed, gone.
          async.isLoading
              ? RdInfoCard(text: l10n.redesignTodayLoading, loading: true)
              : RdInfoCard(
                  text: async.hasError ? l10n.redesignTodayLoadFailed : l10n.redesignPersonNotFound,
                  icon: Icons.person_off_outlined,
                  // Retry only helps after an error, not when it is gone.
                  action: async.hasError
                      ? RdOutlineButton(
                        label: l10n.redesignCommonRetry,
                        onPressed: () => ref.invalidate(personProvider(id)),
                      )
                      : null,
                )
        else ...[
          _segments(past: _pastChoice ?? hasLeft),
          // Swipe between "Kommend" and "Vergangen" like the Termine page.
          RdSwipeSwitch<bool>(
            values: const [false, true],
            selected: _pastChoice ?? hasLeft,
            onChanged: (past) => setState(() => _pastChoice = past),
            onDrag: (pos) => _swipePos.value = pos,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: (_pastChoice ?? hasLeft)
                  ? _history(
                      canEdit: canEdit,
                      hasLeft: hasLeft,
                      canOpenTermin: canOpenTermin,
                      joined: person.joined,
                    )
                  : _upcoming(canOpenTermin: canOpenTermin),
            ),
          ),
        ],
      ],
    );
  }

  /// "Kommend | Vergangen · 92 %" (rate of the current season); the thumb
  /// follows the finger while the list below is swiped.
  Widget _segments({required bool past}) {
    final l10n = context.l10n;
    final stats = ref.watch(personAttendanceStatsProvider(_id)).valueOrNull;
    final counted = _intOf(stats?['counted'] ?? stats?['total']);
    final pastLabel = stats != null && counted > 0
        ? l10n.redesignEventsPastRate(_intOf(stats['percentage']))
        : l10n.redesignEventsPast;
    return ValueListenableBuilder<double?>(
      valueListenable: _swipePos,
      builder: (context, pos, _) => RdSegmented<bool>(
        values: const [false, true],
        selected: past,
        position: pos,
        labelOf: (past) => past ? pastLabel : l10n.redesignEventsUpcoming,
        onChanged: (past) => setState(() => _pastChoice = past),
      ),
    );
  }

  /// Date tile of a list row ("SA" over "1").
  Widget _dateTile(DateTime? date) => RdDateTile(
        weekday: date == null ? '' : DateFormat.E(currentIntlLocale()).format(date).replaceAll('.', ''),
        day: date == null ? '–' : '${date.day}',
      );

  /// Month and year ("Okt. 2026"), for rows without a title.
  String _month(DateTime? date) => date == null ? '' : DateFormat.yMMM(currentIntlLocale()).format(date);

  String _join(List<String?> parts) => parts.whereType<String>().where((s) => s.isNotEmpty).join(' · ');

  /// [items] by week and month, each section as one list.
  List<Widget> _sections(
    List<Map<String, dynamic>> items, {
    required bool past,
    required Widget Function(Map<String, dynamic>) row,
  }) {
    return [
      for (final section in rdGroupEvents(items, (i) => i['date']?.toString(), past: past)) ...[
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: RdGroupLabel(rdEventSectionTitle(context.l10n, section, past: past)),
        ),
        RdGroupedList(children: [for (final item in section.items) row(item)]),
      ],
      // Entries without a readable date stay visible at the end.
      if (items.any((i) => historyDateOf(i) == null)) ...[
        const SizedBox(height: 14),
        RdGroupedList(children: [for (final item in items.where((i) => historyDateOf(i) == null)) row(item)]),
      ],
    ];
  }

  VoidCallback? _openTermin(Map<String, dynamic> item, {required bool canOpenTermin}) {
    final attendanceId = item['attendanceId'];
    if (!canOpenTermin || attendanceId is! int) return null;
    return () => context.push(RedesignRoutes.event(attendanceId));
  }

  /// "Kommend": the coming Termine with the answer of the person.
  List<Widget> _upcoming({required bool canOpenTermin}) {
    final l10n = context.l10n;
    final async = ref.watch(upcomingAttendancesProvider(_id));
    final upcoming = async.valueOrNull;
    if (upcoming == null) {
      return [
        const SizedBox(height: 14),
        async.hasError
            ? RdInfoCard(
                text: l10n.redesignTodayLoadFailed,
                icon: Icons.cloud_off_outlined,
                action: RdOutlineButton(
                  label: l10n.redesignCommonRetry,
                  onPressed: () => ref.invalidate(upcomingAttendancesProvider(_id)),
                ),
              )
            : RdInfoCard(text: l10n.redesignTodayLoading, loading: true),
      ];
    }
    if (upcoming.isEmpty) {
      return [
        const SizedBox(height: 14),
        RdInfoCard(text: l10n.redesignHistoryNoUpcoming, icon: Icons.event_available_outlined),
      ];
    }
    return _sections(upcoming, past: false, row: (item) {
      final date = historyDateOf(item);
      final title = item['meetingName']?.toString() ?? '';
      return RdListRow(
        leading: _dateTile(date),
        title: title.isNotEmpty ? title : _month(date),
        subtitle: _join([item['timeRange']?.toString(), item['notes']?.toString()]),
        trailing: rdOwnStatusPill(l10n, AttendanceStatus.fromValue(_intOf(item['status']))),
        showChevron: false,
        onTap: _openTermin(item, canOpenTermin: canOpenTermin),
      );
    });
  }

  /// "Vergangen": the current season with a chip per status, then
  /// "Frühere Saisons zeigen" and, once everything shows, "Dabei seit …".
  List<Widget> _history({
    required bool canEdit,
    required bool hasLeft,
    required bool canOpenTermin,
    required String? joined,
  }) {
    final l10n = context.l10n;
    final historyAsync = ref.watch(personHistoryProvider(_id));
    return historyAsync.when(
      loading: () => [const SizedBox(height: 14), RdInfoCard(text: l10n.redesignTodayLoading, loading: true)],
      error: (_, __) => [
        const SizedBox(height: 14),
        RdInfoCard(
          text: l10n.redesignTodayLoadFailed,
          icon: Icons.cloud_off_outlined,
          action: RdOutlineButton(
            label: l10n.redesignCommonRetry,
            onPressed: () => ref.invalidate(personHistoryProvider(_id)),
          ),
        ),
      ],
      data: (history) {
        if (history.isEmpty) {
          return [const SizedBox(height: 14), RdInfoCard(text: l10n.redesignHistoryEmpty, icon: Icons.history)];
        }
        final seasonStart = seasonStartDay(ref.watch(currentTenantProvider)?.seasonStart);
        final split = splitHistoryBySeason(history, seasonStart);
        // Archived persons see everything at once (like before).
        final showEarlier = (_showEarlier || hasLeft) && split.earlier.isNotEmpty;
        final everything = split.earlier.isEmpty || showEarlier;
        Widget row(Map<String, dynamic> item) => _historyRow(item, canEdit: canEdit, canOpenTermin: canOpenTermin);

        // Chips count what is in view; a chip without entries is hidden.
        final inView = [
          ...split.current,
          if (showEarlier)
            for (final season in split.earlier) ...season.items,
        ];
        final counts = <HistoryFilter, int>{};
        for (final item in inView) {
          final f = historyFilterOf(item);
          if (f != null) counts[f] = (counts[f] ?? 0) + 1;
        }
        // A chosen chip whose entries are gone falls back to "Alle".
        final filter = counts.containsKey(_filter) ? _filter : HistoryFilter.all;
        final current = filterHistory(split.current, filter);

        return [
          if (counts.isNotEmpty) ...[const SizedBox(height: 12), _filterChips(counts, filter)],
          if (current.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: RdInfoCard(
                text: filter != HistoryFilter.all
                    ? l10n.redesignHistoryNoMatch
                    : split.earlier.isEmpty
                        ? l10n.redesignHistoryEmpty
                        : l10n.redesignHistoryNoneThisSeason,
                icon: Icons.history,
              ),
            )
          else
            ..._sections(current, past: true, row: row),
          if (seasonStart != null && split.earlier.isNotEmpty) ...[
            const SizedBox(height: 18),
            Center(
              child: Text(
                l10n.redesignHistorySeasonStart(DateFormat.yMMMd(currentIntlLocale()).format(seasonStart)),
                style: RdType.meta(context.rd, size: 13),
              ),
            ),
            if (!showEarlier)
              Center(
                child: RdTextLink(
                  label: l10n.redesignHistoryShowEarlier,
                  onTap: () => setState(() => _showEarlier = true),
                ),
              ),
          ],
          if (showEarlier)
            for (final season in split.earlier)
              ..._season(
                season,
                filter: filter,
                row: row,
                // Archived persons see everything at once (like before); a
                // chosen chip opens the seasons it has entries in.
                openByDefault: hasLeft || (filter != HistoryFilter.all && filterHistory(season.items, filter).isNotEmpty),
              ),
          if (everything) _joinedLine(joined),
        ];
      },
    );
  }

  /// "Alle", "Entschuldigt · 2", "Verspätet · 1", "Abwesend · 1",
  /// "Gespräche · 1" (only the ones with entries).
  Widget _filterChips(Map<HistoryFilter, int> counts, HistoryFilter selected) {
    final l10n = context.l10n;
    String labelOf(HistoryFilter f, int n) => switch (f) {
          HistoryFilter.all => l10n.redesignCommonAll,
          HistoryFilter.excused => l10n.redesignHistoryFilterExcused(n),
          HistoryFilter.late => l10n.redesignHistoryFilterLate(n),
          HistoryFilter.absent => l10n.redesignHistoryFilterAbsent(n),
          HistoryFilter.talks => l10n.redesignHistoryFilterTalks(n),
        };
    final chips = [
      HistoryFilter.all,
      for (final f in HistoryFilter.values)
        if (counts.containsKey(f)) f,
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final f in chips) ...[
            if (f != HistoryFilter.all) const SizedBox(width: 8),
            RdChoiceChip(
              label: labelOf(f, counts[f] ?? 0),
              selected: selected == f,
              onTap: () => setState(() => _filter = selected == f ? HistoryFilter.all : f),
            ),
          ],
        ],
      ),
    );
  }

  /// Stats of the person's Termine from [start] to [end] (rate over the
  /// types that count for the average, every "Verspätet").
  Map<String, int>? _statsBetween(DateTime start, DateTime end) {
    final rows = ref.watch(personAttendanceStatsRowsProvider(_id)).valueOrNull;
    if (rows == null) return null;
    final tenant = ref.watch(currentTenantProvider);
    final now = DateTime.now();
    return computePersonAttendanceStats(
      rows,
      now: end.isBefore(now) ? end : now,
      windowStart: start,
      shiftExcusedAsPresent: tenant?.shiftExcusedAsPresent ?? false,
    );
  }

  /// "88 % · 44 Termine · 2× zu spät" ("44 Termine" when none counts for
  /// the average).
  String _statsLine(Map<String, int> stats) {
    final l10n = context.l10n;
    final late = (stats['lateCount'] ?? 0) + (stats['lateCountExcused'] ?? 0);
    return _join([
      if ((stats['counted'] ?? 0) > 0) l10n.redesignPersonPercent(stats['percentage'] ?? 0),
      l10n.rdStatsEvents(stats['total'] ?? 0),
      if (late > 0) l10n.signoutLateCount(late),
    ]);
  }

  /// One earlier season: a block "Saison 2025/26 · 88 % · 44 Termine" that
  /// opens its Termine by month.
  List<Widget> _season(
    HistorySeason season, {
    required HistoryFilter filter,
    required Widget Function(Map<String, dynamic>) row,
    bool openByDefault = false,
  }) {
    final p = context.rd;
    final l10n = context.l10n;
    // Tapping flips the season from its default.
    final open = _openSeasons.contains(season.start) != openByDefault;
    final stats = _statsBetween(season.start, season.end);
    final items = filterHistory(season.items, filter);
    final title = l10n.redesignHistorySeasonTitle(season.years);
    return [
      const SizedBox(height: 18),
      Semantics(
        button: true,
        expanded: open,
        child: RdCard(
          color: p.soft,
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          // Flips the season away from (or back to) its default.
          onTap: () => setState(() => _openSeasons.remove(season.start) || _openSeasons.add(season.start)),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: p.softText)),
                    if (stats != null)
                      Text(_statsLine(stats), style: TextStyle(fontSize: 14, color: p.softText)),
                  ],
                ),
              ),
              Icon(open ? Icons.expand_less : Icons.expand_more, color: p.softText),
            ],
          ),
        ),
      ),
      if (open)
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: RdInfoCard(text: l10n.redesignHistoryNoMatch, icon: Icons.history),
          )
        else
          ..._sections(items, past: true, row: row),
    ];
  }

  /// "Dabei seit 10. Sept. 2023" over "Insgesamt 91 % · 159 Termine".
  Widget _joinedLine(String? joined) {
    final p = context.rd;
    final l10n = context.l10n;
    final since = DateTime.tryParse(joined ?? '');
    final stats = _statsBetween(DateTime(1900), DateTime.now());
    final total = stats == null
        ? ''
        : _join([
            if ((stats['counted'] ?? 0) > 0) l10n.redesignHistoryOverall(stats['percentage'] ?? 0),
            l10n.rdStatsEvents(stats['total'] ?? 0),
          ]);
    if (since == null && total.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        children: [
          if (since != null)
            Text(
              l10n.redesignHistoryJoinedOn(DateFormat.yMMMd(currentIntlLocale()).format(since)),
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: p.text),
              textAlign: TextAlign.center,
            ),
          if (total.isNotEmpty) Text(total, style: RdType.meta(p, size: 14), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _historyRow(Map<String, dynamic> item, {required bool canEdit, required bool canOpenTermin}) {
    final l10n = context.l10n;
    final p = context.rd;
    // Ionic date pipe: local time (history entries are stored as UTC ISO).
    final date = historyDateOf(item);
    final isAttendance = item['type'] == PlayerHistoryType.attendance.value;

    if (isAttendance) {
      final title = item['meetingName']?.toString() ?? '';
      return RdListRow(
        leading: _dateTile(date),
        title: title.isNotEmpty ? title : _month(date),
        subtitle: _join([item['timeRange']?.toString(), item['notes']?.toString()]),
        trailing: rdHistoryStatusPill(l10n, _intOf(item['status'])),
        showChevron: false,
        onTap: _openTermin(item, canOpenTermin: canOpenTermin),
      );
    }

    return rdPersonHistoryEntryRow(
      context,
      item,
      trailing: canEdit
          ? IconButton(
              tooltip: l10n.redesignHistoryMore,
              icon: Icon(Icons.more_horiz, color: p.text2),
              onPressed: () => _delete(item),
            )
          : null,
    );
  }

  /// "⋯" › "Eintrag löschen": same removal as the old accordion. The
  /// group is held before the first await; after a group switch nothing
  /// is written.
  Future<void> _delete(Map<String, dynamic> item) async {
    final l10n = context.l10n;
    final container = ProviderScope.containerOf(context, listen: false);
    final tenantId = container.read(currentTenantIdProvider);
    final repo = container.read(playerRepositoryWithTenantProvider);
    final id = _id;
    final action = await showRdChoiceSheet<bool>(
      context,
      title: l10n.redesignHistoryMore,
      options: [(true, l10n.redesignHistoryRemove)],
    );
    if (action != true || !mounted) return;
    final confirmed = await showAppConfirm(
      context,
      // Ionic removeHis alert: header only; the Beta names the action
      // instead of "Ja".
      title: l10n.personRemoveEntry,
      confirmText: l10n.commonRemove,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    if (DemoGuard.blocked()) return; // DEMO_GUARD
    bool sameGroup() => tenantId != null && container.read(currentTenantIdProvider) == tenantId;
    if (!sameGroup()) return;

    try {
      final person = await container.read(personProvider(id).future);
      if (person == null || person.id == null || !sameGroup()) return;
      await repo.updatePlayerFields(person.id!, {'history': historyWithoutEntry(person.history, item)});
      container.invalidate(personProvider(id));
      container.invalidate(personHistoryProvider(id));
      container.invalidate(realtimePlayersProvider);
      if (mounted) ToastHelper.showSuccess(context, l10n.personEntryRemoved);
    } catch (_) {
      if (mounted) ToastHelper.showError(context, l10n.personEntryRemoveFailed);
    }
  }
}
