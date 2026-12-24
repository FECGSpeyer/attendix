import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/attendance_providers.dart';
import '../../../../core/providers/history_providers.dart';
import '../../../../core/providers/song_providers.dart';
import '../../../../core/providers/tenant_providers.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/design_theme.dart';
import '../../../../core/utils/demo_guard.dart';
import '../../../../core/utils/error_message.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../../data/models/history/history_entry.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/adaptive/adaptive.dart';
import '../../../settings/data/manage_logic.dart' show RdManageEntry;
import '../../../settings/presentation/widgets/manage/manage_entries.dart' show rdManageTitle;
import '../../../settings/presentation/widgets/manage/manage_list.dart';
import '../../../../shared/widgets/components/components.dart';
import '../widgets/history/played_works_sheet.dart';

/// REDESIGN: Verwaltung › Werkhistorie in the template "Verwaltungsliste"
/// (canvas "Beta: Gruppe und Daten", board "G4 Werkhistorie"). Replaces the
/// old history modal while the Beta is on: search on top, the entries by
/// date as sections (work, conductor), a tap offers "Entfernen", "+" adds
/// works played on a date in one sheet (works, conductor, date). Same data
/// and writes as the old page.
class RdWorkHistoryPage extends ConsumerStatefulWidget {
  const RdWorkHistoryPage({super.key});

  @override
  ConsumerState<RdWorkHistoryPage> createState() => _RdWorkHistoryPageState();
}

class _RdWorkHistoryPageState extends ConsumerState<RdWorkHistoryPage> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _stillIn(int? tenantId) => mounted && tenantId != null && ref.read(currentTenantIdProvider) == tenantId;

  Future<void> _refresh() async {
    ref.invalidate(performanceHistoryProvider);
    await ref.read(performanceHistoryProvider.future).catchError((_) => const <HistoryEntry>[]);
  }

  List<HistoryEntry> _filter(List<HistoryEntry> history) {
    if (_query.isEmpty) return history;
    final q = _query.toLowerCase();
    return history
        .where(
          (e) =>
              (e.songName?.toLowerCase().contains(q) ?? false) ||
              (e.songNumber?.toLowerCase().contains(q) ?? false) ||
              e.displayConductor.toLowerCase().contains(q),
        )
        .toList();
  }

  String _songTitle(HistoryEntry e) =>
      [if ((e.songNumber ?? '').isNotEmpty) e.songNumber!, e.songName ?? ''].where((s) => s.isNotEmpty).join(' ');

  Future<void> _remove(HistoryEntry entry) async {
    if (entry.id == null) return;
    final l10n = context.l10n;
    final tenantId = ref.read(currentTenantIdProvider);
    final container = ProviderScope.containerOf(context, listen: false);
    final repo = ref.read(attendanceRepositoryWithTenantProvider);
    final confirmed = await showAppConfirm(
      context,
      title: l10n.historyRemoveConfirm,
      message: _songTitle(entry),
      confirmText: l10n.commonDelete,
      destructive: true,
    );
    if (!confirmed || !_stillIn(tenantId) || DemoGuard.blocked()) return;
    try {
      await repo.deleteHistoryEntry(entry.id!);
      container.invalidate(performanceHistoryProvider);
      // "Zuletzt gespielt" on the Werk page comes from the enriched list.
      container.invalidate(songsProvider);
      if (mounted) ToastHelper.showSuccess(context, l10n.historyFlutterEntryDeleted);
    } catch (e) {
      if (mounted) ToastHelper.showError(context, l10n.attendanceFlutterErrorWith(friendlyErrorMessage(e)));
    }
  }

  Future<void> _add() => rdAddPlayedWorks(context, ref);

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    // Like the old entry: not in general groups (open by URL → Ich).
    if (ref.watch(currentTenantProvider.select((t) => t?.type == 'general'))) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go(RedesignRoutes.me);
      });
      return const SizedBox.shrink();
    }
    final async = ref.watch(performanceHistoryProvider);
    // Old page: works are loaded on open so "+" is quick.
    ref.watch(planSongsProviderHistory);
    final history = rdLoadedValue(async);
    final shown = history == null ? null : _filter(history);

    List<RdManageListSection>? sections;
    if (shown != null) {
      final byDate = <String, List<HistoryEntry>>{};
      for (final e in shown) {
        byDate.putIfAbsent(e.formattedDate, () => []).add(e);
      }
      sections = [
        for (final MapEntry(key: date, value: entries) in byDate.entries)
          RdManageListSection(
            key: date,
            title: date,
            items: [
              for (final (i, e) in entries.indexed)
                RdManageListItem(
                  id: e.id ?? '$date-$i',
                  title: _songTitle(e),
                  subtitle: e.displayConductor,
                  // Old page: the number of rehearsals (when not 0).
                  count: e.count != 0 ? context.l10n.historyRehearsals(e.count) : null,
                  icon: Icons.music_note_outlined,
                  onTap: e.id == null ? null : () => _remove(e),
                ),
            ],
          ),
      ];
    }

    return RdManageListPage(
      title: rdManageTitle(l10n, RdManageEntry.workHistory),
      // Opened from the Werke tab's "•••" (and Werk bearbeiten).
      backLabel: l10n.redesignTabWorks,
      onBack: () => rdBack(context, RedesignRoutes.works),
      intro: l10n.rdWmHistoryIntro,
      header:
          history == null || history.isEmpty
              ? null
              : TextField(
                controller: _search,
                onChanged: (v) => setState(() => _query = v.trim()),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: l10n.historySearchSong,
                  prefixIcon: Icon(Icons.search, color: p.text2),
                  suffixIcon:
                      _query.isEmpty
                          ? null
                          : IconButton(
                            icon: Icon(Icons.close, color: p.text2),
                            tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                            onPressed: () {
                              _search.clear();
                              setState(() => _query = '');
                            },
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
      sections: sections,
      loadFailed: async.hasError && !async.isLoading,
      onRetry: () => ref.invalidate(performanceHistoryProvider),
      emptyText: _query.isEmpty ? l10n.historyNoneYet : l10n.historyNoneFound,
      emptyIcon: _query.isEmpty ? Icons.music_note_outlined : Icons.search_off,
      addLabel: l10n.historyAddSongs,
      onAdd: _add,
      onRefresh: _refresh,
    );
  }
}
