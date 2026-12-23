import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/design_theme.dart';
import '../../../../core/utils/dashboard_utils.dart';
import '../../../../core/utils/toast_helper.dart' show ToastHelper;
import '../../../../core/theme/app_palette.dart' show RdPalette;
import '../../../../data/models/dashboard/dashboard_models.dart' show DashboardSongEntry;
import '../../../../data/models/person/person.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/components/components.dart';
import '../../../../shared/widgets/components/desktop.dart' show rdTodayColumns;
import '../../../settings/presentation/widgets/manage/settings_sheets.dart' show RdListNote;
import '../../data/providers/today_layout_providers.dart';
import '../../data/today_layout.dart';
import 'today_common.dart';

/// Name of a part of "Heute" in "Heute anpassen".
String rdTodayCardLabel(AppLocalizations l10n, String id) => switch (id) {
      TodayCardIds.nextEvent => l10n.rdTodayLayoutNextEvent,
      TodayCardIds.attention => l10n.rdTodayLayoutAttention,
      TodayCardIds.myTasks => l10n.rdTodayLayoutMyTasks,
      TodayCardIds.birthdays => l10n.rdTodayLayoutBirthdays,
      TodayCardIds.nextPlan => l10n.rdTodayLayoutNextPlan,
      TodayCardIds.currentSongs => l10n.rdTodayLayoutCurrentSongs,
      TodayCardIds.absences => l10n.rdTodayLayoutAbsences,
      TodayCardIds.memberChanges => l10n.rdTodayLayoutMemberChanges,
      _ => id,
    };

/// "Heute anpassen" below the parts of "Heute".
class RdTodayCustomizeLink extends StatelessWidget {
  const RdTodayCustomizeLink({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Center(
        child: TextButton.icon(
          key: const Key('rd-today-customize'),
          onPressed: () => showRdTodayCustomizeSheet(context),
          style: TextButton.styleFrom(foregroundColor: p.link, minimumSize: const Size(44, 44)),
          icon: const Icon(Icons.dashboard_customize_outlined, size: 18),
          label: Text(context.l10n.rdTodayLayoutCustomize, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }
}

/// Shown instead of the parts when all of them are switched off.
class RdTodayAllHidden extends StatelessWidget {
  const RdTodayAllHidden({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return RdInfoCard(
      key: const Key('rd-today-all-hidden'),
      text: l10n.rdTodayLayoutAllHidden,
      icon: Icons.visibility_off_outlined,
      action: RdOutlineButton(
        label: l10n.rdTodayLayoutCustomize,
        onPressed: () => showRdTodayCustomizeSheet(context),
      ),
    );
  }
}

/// "Heute anpassen": switch parts of "Heute" on and off and drag them into
/// order. Every change is saved at once (for this group, on every device).
Future<void> showRdTodayCustomizeSheet(BuildContext context) {
  return showRdSheet<void>(context, const _CustomizeSheet());
}

class _CustomizeSheet extends ConsumerWidget {
  const _CustomizeSheet();

  Future<void> _save(BuildContext context, Future<void> Function() write) async {
    final l10n = context.l10n;
    try {
      await write();
    } catch (_) {
      if (context.mounted) ToastHelper.showError(context, l10n.rdTodayLayoutSaveFailed);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final cards = ref.watch(availableTodayCardsProvider);
    final notifier = ref.read(todayLayoutNotifierProvider.notifier);
    final columns = rdTodayColumns(context);
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        // Title on the left, "Fertig" on the right: the centred head of
        // RdSheetHead cut "Heute anpassen" off on a phone (it reserves
        // room for "Abbrechen", which this sheet has not).
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 0, 8),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(l10n.rdTodayLayoutCustomize, style: RdType.section(p)),
                ),
              ),
              TextButton(
                key: const Key('rd-today-customize-done'),
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  l10n.redesignCommonDone,
                  style: TextStyle(color: p.link, fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        RdCard(
          padding: EdgeInsets.zero,
          child: ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            onReorderItem: (from, to) => _save(context, () => notifier.reorder(from, to)),
            children: [
              for (var i = 0; i < cards.length; i++)
                Material(
                  key: ValueKey('rd-today-card-${cards[i].id}'),
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _save(context, () => notifier.setVisible(cards[i].id, !cards[i].visible)),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 52),
                      child: Row(
                        children: [
                          ReorderableDragStartListener(
                            index: i,
                            child: Tooltip(
                              message: l10n.rdTodayLayoutMove,
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Icon(Icons.drag_handle, color: p.text2),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              rdTodayCardLabel(l10n, cards[i].id),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: cards[i].visible ? p.text : p.text2,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Switch.adaptive(
                              key: Key('rd-today-card-switch-${cards[i].id}'),
                              value: cards[i].visible,
                              activeTrackColor: p.primary,
                              onChanged: (v) => _save(context, () => notifier.setVisible(cards[i].id, v)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        RdListNote(columns ? l10n.rdTodayLayoutHintDesktop : l10n.rdTodayLayoutHint),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            key: const Key('rd-today-customize-reset'),
            onPressed: () => _save(context, notifier.reset),
            style: TextButton.styleFrom(foregroundColor: p.link, minimumSize: const Size(44, 44)),
            child: Text(l10n.rdTodayLayoutReset, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          ),
        ),
      ],
    );
  }
}

/// Section of an old dashboard card: title, grey range on the right, rows.
class _Section extends StatelessWidget {
  const _Section({super.key, required this.title, this.range, required this.top, required this.child});

  final String title;
  final String? range;
  final double top;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(top: top),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [RdSectionHeader(title, trailing: range), child],
        ),
      );
}

/// Loading, failure and empty state of a [_Section].
Widget _sectionState<T>(BuildContext context, AsyncValue<List<T>> async, String empty, Widget Function(List<T>) rows) {
  final l10n = context.l10n;
  final items = async.valueOrNull;
  if (items == null) {
    return async.hasError
        ? RdInfoCard(text: l10n.redesignTodayLoadFailed, icon: Icons.error_outline)
        : RdInfoCard(text: l10n.redesignTodayLoading, loading: true);
  }
  if (items.isEmpty) return RdInfoCard(text: empty, icon: Icons.check_circle_outline);
  return rows(items);
}

void _openPerson(BuildContext context, Person? person) {
  final id = person?.id;
  if (id != null) context.push(RedesignRoutes.person(id));
}

/// "Abwesenheiten" (old dashboard card): absences of the last 4 weeks and
/// everyone paused, newest first.
class RdTodayAbsencesSection extends ConsumerWidget {
  const RdTodayAbsencesSection({super.key, this.top = 24, this.max = 6});

  final double top;
  final int max;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    return _Section(
      key: const Key('rd-today-absences'),
      title: l10n.rdTodayLayoutAbsences,
      range: l10n.rdTodayLayoutLast4Weeks,
      top: top,
      child: _sectionState<AbsenceEntry>(
        context,
        ref.watch(todayAbsencesProvider),
        l10n.rdTodayLayoutNoAbsences,
        (entries) => RdGroupedList(
          children: [
            for (final e in entries.take(max))
              RdListRow(
                leading: RdRowIcon(
                  e.isPause ? Icons.pause_rounded : Icons.event_busy_outlined,
                  color: e.isPause ? p.text2 : p.excused,
                  background: e.isPause ? p.line : p.excusedSoft,
                ),
                title: '${e.firstName} ${e.lastName}'.trim(),
                subtitle: DashboardUtils.absenceSubtitle(e),
                trailing: RdPill(
                  e.isPause ? l10n.rdTodayLayoutPaused : l10n.rdTodayLayoutAbsent,
                  tone: e.isPause ? null : RdTone.excused,
                ),
                onTap: e.person?.id == null ? null : () => _openPerson(context, e.person),
              ),
            if (entries.length > max)
              RdListRow(
                title: l10n.redesignTodayMoreCount(entries.length - max),
                titleColor: p.text2,
                showChevron: false,
              ),
          ],
        ),
      ),
    );
  }
}

/// "Neu dabei und ausgetreten" (old dashboard card): joins and leaves of
/// the last 60 days, newest first.
class RdTodayMemberChangesSection extends ConsumerWidget {
  const RdTodayMemberChangesSection({super.key, this.top = 24});

  final double top;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    return _Section(
      key: const Key('rd-today-member-changes'),
      title: l10n.rdTodayLayoutMemberChanges,
      range: l10n.rdTodayLayoutLast60Days,
      top: top,
      child: _sectionState<MemberChange>(
        context,
        ref.watch(todayMemberChangesProvider),
        l10n.rdTodayLayoutNoMemberChanges,
        (changes) => RdGroupedList(
          children: [
            for (final c in changes)
              RdListRow(
                leading: RdRowIcon(
                  c.joined ? Icons.person_add_alt_1_outlined : Icons.person_remove_outlined,
                  color: c.joined ? p.present : p.absent,
                  background: c.joined ? p.presentSoft : p.absentSoft,
                ),
                title: '${c.person.firstName} ${c.person.lastName}'.trim(),
                subtitle: DashboardUtils.relativeDays(c.date),
                trailing: RdPill(
                  c.joined ? l10n.rdTodayLayoutJoined : l10n.rdTodayLayoutLeft,
                  tone: c.joined ? RdTone.present : RdTone.absent,
                ),
                onTap: c.person.id == null ? null : () => _openPerson(context, c.person),
              ),
          ],
        ),
      ),
    );
  }
}

/// "Aktuelle Werke" (old dashboard card): every Werk planned from today on,
/// soonest Termin first, with its Termin.
class RdTodayCurrentSongsSection extends ConsumerWidget {
  const RdTodayCurrentSongsSection({super.key, this.top = 24, this.max = 8});

  final double top;
  final int max;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    return _Section(
      key: const Key('rd-today-current-songs'),
      title: l10n.rdTodayLayoutCurrentSongs,
      top: top,
      child: _sectionState<DashboardSongEntry>(
        context,
        ref.watch(todayCurrentSongsProvider),
        l10n.rdTodayLayoutNoCurrentSongs,
        (entries) => RdGroupedList(
          children: [
            for (final e in entries.take(max))
              RdListRow(
                key: Key('rd-today-song-${e.songId}'),
                leading: _number(p, e),
                title: e.name,
                subtitle: _when(e),
                onTap: () => context.push(RedesignRoutes.work(e.songId)),
              ),
            if (entries.length > max)
              RdListRow(
                title: l10n.redesignTodayMoreCount(entries.length - max),
                titleColor: p.link,
                onTap: () => context.go(RedesignRoutes.works),
              ),
          ],
        ),
      ),
    );
  }

  /// "P12" in a soft tile, a note icon for a Werk without number.
  static Widget _number(RdPalette p, DashboardSongEntry e) {
    final number = e.number == null ? '' : '${e.prefix ?? ''}${e.number}';
    if (number.isEmpty) return RdRowIcon(Icons.music_note_outlined, color: p.softText, background: p.soft);
    return Container(
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: p.soft, borderRadius: BorderRadius.circular(10)),
      child: Text(number, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: p.softText)),
    );
  }

  /// "Gesamtprobe · in 2 Tagen · Anna Berg".
  static String _when(DashboardSongEntry e) {
    final date = DashboardUtils.parse(e.date);
    return [
      if (e.typeLabel != null && e.typeLabel!.isNotEmpty) e.typeLabel!,
      date != null ? DashboardUtils.relativeDays(date) : e.dateLabel,
      if (e.conductorName != null && e.conductorName!.isNotEmpty) e.conductorName!,
    ].join(' · ');
  }
}
