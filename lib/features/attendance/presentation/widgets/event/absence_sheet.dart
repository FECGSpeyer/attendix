import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../../core/providers/signout_providers.dart';
import '../../../../../core/providers/tenant_providers.dart';
import '../../../../../core/theme/design_theme.dart';
import '../../../../../core/utils/event_list_utils.dart';
import '../../../../../data/models/person/person.dart';
import '../../../../../data/repositories/sign_in_out_repository.dart';
import '../../../../../l10n/l10n.dart';
import '../../../../../core/providers/player_absence_providers.dart' show playerAbsenceRepositoryWithTenantProvider;
import '../../../../../data/repositories/player_absence_repository.dart' show PlayerAbsenceRepository;
import '../../../../people/presentation/widgets/planned_absences.dart' show AbsenceInput;
import '../../../../self_service/presentation/widgets/self_service_absences.dart';
import '../../../../../shared/widgets/components/components.dart';
import '../../../../../core/logic/dates.dart';

/// Own upcoming Termine of the current group between [from] and [until]
/// (both days included); what an absence in that period will excuse.
List<CrossTenantPersonAttendance> rdTermineInRange(
  List<CrossTenantPersonAttendance> upcoming,
  DateTime from,
  DateTime until, {
  int? tenantId,
}) {
  final first = DateTime(from.year, from.month, from.day);
  final last = DateTime(until.year, until.month, until.day);
  return upcoming.where((a) {
    if (a.id == null) return false;
    if (tenantId != null && a.tenantId != tenantId) return false;
    final d = EventListUtils.parse(a.date);
    if (d == null) return false;
    final day = DateTime(d.year, d.month, d.day);
    return !day.isBefore(first) && !day.isAfter(last);
  }).toList();
}

/// Next range after tapping [day] (first tap: start, second: end; a day
/// before the start becomes the new start; a third tap starts again).
({DateTime? from, DateTime? until}) rdNextRange(DateTime? from, DateTime? until, DateTime day) {
  if (from == null || until != null) return (from: day, until: null);
  if (day.isBefore(from)) return (from: day, until: from);
  return (from: from, until: day);
}

/// REDESIGN: "Abwesenheit" (canvas S5): pick the period in a month view,
/// a reason, and see which Termine it excuses. Saves through
/// [saveSelfServiceAbsence] (same write and messages as "Meine Termine");
/// "Pausieren" opens the existing pause flow.
Future<void> showRdAbsenceSheet(
  BuildContext context,
  WidgetRef ref,
  Person player, {
  required bool canSelfPause,
}) async {
  final result = await showModalBottomSheet<Object>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: context.rd.bg,
    builder: (_) => _AbsenceSheet(canSelfPause: canSelfPause),
  );
  if (!context.mounted) return;
  if (result is AbsenceInput) {
    // Own duties are Termine like the others here (rdSignoutDataProvider).
    await saveSelfServiceAbsence(context, ref, player, result, useDutyView: false);
  } else if (result == _pause) {
    await selfServicePause(context, ref, player);
  }
}

/// REDESIGN: the same sheet when the leadership enters an absence for
/// someone else ("Abwesenheit für Lea", `addPlannedAbsenceFlow`). Returns
/// the input or null; the caller saves it for [personId] as before.
/// "Betrifft N Termine" counts the person's coming Termine in the period
/// that are not excused yet (what the save changes).
Future<AbsenceInput?> showRdAbsenceInputSheet(
  BuildContext context, {
  required int personId,
  required String title,
  String? hint,
}) {
  return showModalBottomSheet<AbsenceInput>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: context.rd.bg,
    builder: (_) => _AbsenceSheet(canSelfPause: false, personId: personId, title: title, hint: hint),
  );
}

/// Termine the save of an absence for someone else excuses
/// ([PlayerAbsenceRepository.upcomingToExcuse], the query of the save):
/// key (personId, from, until) as `yyyy-MM-dd`.
final rdOtherAbsenceTermineProvider = FutureProvider.autoDispose
    .family<List<({String? date, String title})>, (int, String, String)>((ref, key) async {
      final repo = ref.watch(playerAbsenceRepositoryWithTenantProvider);
      if (!repo.hasTenantId) return const [];
      final rows = await repo.upcomingToExcuse(personId: key.$1, fromDate: key.$2, untilDate: key.$3);
      return [
        for (final r in rows)
          if (r['attendance'] case final Map<String, dynamic> a)
            (date: a['date']?.toString(), title: rdAbsenceTermTitle(a)),
      ];
    });

/// Title of a Termin row like "Kommende Termine": its Info, else the type.
String rdAbsenceTermTitle(Map<String, dynamic> attendance) {
  final info = attendance['typeInfo']?.toString() ?? '';
  if (info.isNotEmpty) return info;
  final type = attendance['attType'];
  return type is Map ? (type['name']?.toString() ?? '') : '';
}

const _pause = 'pause';

class _AbsenceSheet extends ConsumerStatefulWidget {
  const _AbsenceSheet({required this.canSelfPause, this.personId, this.title, this.hint});

  final bool canSelfPause;

  /// Someone else (leadership): their Termine, [title] and [hint].
  final int? personId;
  final String? title;
  final String? hint;

  @override
  ConsumerState<_AbsenceSheet> createState() => _AbsenceSheetState();
}

class _AbsenceSheetState extends ConsumerState<_AbsenceSheet> {
  bool _pauseTab = false;
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _from;
  DateTime? _until;
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  static String _iso(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  bool get _valid => _from != null && _until != null && _reason.text.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final tenant = ref.watch(currentTenantProvider);
    final reasons = EventListUtils.absenceReasonsOf(tenant?.absenceReasons);
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxHeight = constraints.maxHeight;
        final height = maxHeight.isFinite ? math.min(maxHeight, 820.0) : null;
        final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
        return SizedBox(
          height: height,
          child: Padding(
            padding: EdgeInsets.only(bottom: height == null ? bottomInset : math.min(bottomInset, height)),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(header: true, child: Text(widget.title ?? l10n.redesignAbsenceTitle, style: RdType.cardTitle(p))),
                  if (widget.canSelfPause) ...[
                    const SizedBox(height: 14),
                    RdSegmented<bool>(
                      values: const [false, true],
                      selected: _pauseTab,
                      labelOf: (pause) => pause ? l10n.redesignAbsencePause : l10n.redesignAbsenceRange,
                      onChanged: (v) => setState(() => _pauseTab = v),
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (_pauseTab) ...[
                    Text(l10n.redesignAbsencePauseHint, style: RdType.body(p)),
                    const SizedBox(height: 18),
                    RdPrimaryButton(
                      label: l10n.redesignAbsencePauseButton,
                      icon: Icons.pause_circle_outline,
                      onPressed: () => Navigator.of(context).pop(_pause),
                    ),
                  ] else
                    ..._rangeChildren(context, reasons),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _rangeChildren(BuildContext context, List<String> reasons) {
    final p = context.rd;
    final l10n = context.l10n;
    final locale = currentIntlLocale();
    final from = _from;
    final until = _until;
    String day(DateTime d) => DateFormat.MMMd(locale).format(d);
    final period =
        from == null
            ? l10n.redesignAbsenceChooseStart
            : until == null
            ? '${day(from)} · ${l10n.redesignAbsenceChooseEnd}'
            : '${day(from)} – ${day(until)}';
    final other = widget.personId;
    final List<({String? date, String title})>? affected;
    if (other != null) {
      // Someone else: their coming Termine the save excuses.
      final fmt = DateFormat('yyyy-MM-dd');
      affected =
          from == null || until == null
              ? null
              : ref.watch(rdOtherAbsenceTermineProvider((other, fmt.format(from), fmt.format(until)))).valueOrNull;
    } else {
      // Same Termine the save changes (selfServiceAbsenceCandidateIds): no
      // unassigned duties; own duties count like in "Heute".
      final data = ref.watch(signoutDataProvider).valueOrNull;
      affected =
          from == null || until == null || data == null
              ? null
              : [
                for (final a in rdTermineInRange(
                  absenceCandidates(data, useDutyView: false),
                  from,
                  until,
                  tenantId: ref.watch(currentTenantIdProvider),
                ))
                  (date: a.date, title: a.eventTitle),
              ];
    }

    return [
      RdCard(
        padding: const EdgeInsets.all(12),
        child: _MonthGrid(
          month: _month,
          from: from,
          until: until,
          // Someone else (old input): also a period that already started,
          // from last year on.
          firstDay: widget.personId == null ? null : DateTime(DateTime.now().year - 1),
          onMonth: (m) => setState(() => _month = m),
          onDay:
              (d) => setState(() {
                final next = rdNextRange(_from, _until, d);
                _from = next.from;
                _until = next.until;
              }),
        ),
      ),
      const SizedBox(height: 14),
      RdGroupedList(
        children: [
          _PeriodRow(
            label: l10n.redesignAbsencePeriod,
            period: period,
            resetTooltip: l10n.redesignAbsenceReset,
            onReset:
                from == null
                    ? null
                    : () => setState(() {
                      _from = null;
                      _until = null;
                    }),
          ),
        ],
      ),
      const SizedBox(height: 14),
      RdGroupLabel(l10n.redesignAbsenceReason),
      if (reasons.isNotEmpty) ...[
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final r in reasons)
              RdChoiceChip(label: r, selected: _reason.text.trim() == r, onTap: () => setState(() => _reason.text = r)),
          ],
        ),
        const SizedBox(height: 10),
      ],
      TextField(
        controller: _reason,
        textCapitalization: TextCapitalization.sentences,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: l10n.redesignAbsenceReasonHint,
          filled: true,
          fillColor: p.surface,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(p.buttonRadius), borderSide: BorderSide.none),
        ),
      ),
      if (affected != null) ...[
        const SizedBox(height: 14),
        RdCard(
          color: affected.isEmpty ? null : p.excusedSoft,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                other != null
                    ? l10n.redesignAbsenceAffectsOther(affected.length)
                    : l10n.redesignAbsenceAffects(affected.length),
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: p.text),
              ),
              if (affected.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  affected
                      .take(6)
                      .map((a) {
                        final d = EventListUtils.parse(a.date);
                        final date =
                            d == null
                                ? ''
                                : '${DateFormat.E(locale).format(d).replaceAll('.', '')} ${DateFormat('d.M.').format(d)}';
                        return '$date ${a.title}'.trim();
                      })
                      .join(' · '),
                  style: RdType.meta(p, size: 13),
                ),
              ],
            ],
          ),
        ),
      ],
      if (widget.hint != null) ...[const SizedBox(height: 14), RdHintBox(widget.hint!)],
      const SizedBox(height: 18),
      RdPrimaryButton(
        label: l10n.redesignAbsenceSubmit,
        onPressed:
            _valid
                ? () => Navigator.of(
                  context,
                ).pop(AbsenceInput(reason: _reason.text.trim(), fromDate: _iso(_from!), untilDate: _iso(_until!)))
                : null,
      ),
    ];
  }
}

/// Month view with a selectable period (from [firstDay], default today).
class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.from,
    required this.until,
    required this.onMonth,
    required this.onDay,
    this.firstDay,
  });

  /// First day that can be picked (default today).
  final DateTime? firstDay;

  final DateTime month;
  final DateTime? from;
  final DateTime? until;
  final ValueChanged<DateTime> onMonth;
  final ValueChanged<DateTime> onDay;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final locale = currentIntlLocale();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final first = firstDay ?? today;
    final thisMonth = DateTime(first.year, first.month);
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    final lead = DateTime(month.year, month.month).weekday - 1; // Monday first
    final monday = DateTime(2024, 1, 1); // a Monday
    final last = until ?? from;

    bool inRange(DateTime d) => from != null && last != null && !d.isBefore(from!) && !d.isAfter(last);

    return Column(
      children: [
        Row(
          children: [
            IconButton(
              tooltip: l10n.redesignAbsencePrevMonth,
              onPressed: month.isAfter(thisMonth) ? () => onMonth(DateTime(month.year, month.month - 1)) : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Center(
                child: Text(
                  DateFormat.yMMMM(locale).format(month),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: RdType.section(p),
                ),
              ),
            ),
            IconButton(
              tooltip: l10n.redesignAbsenceNextMonth,
              onPressed: () => onMonth(DateTime(month.year, month.month + 1)),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ExcludeSemantics(
          child: Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Center(
                    child: Text(
                      DateFormat.E(locale).format(rdAddDays(monday, i)).replaceAll('.', ''),
                      style: RdType.meta(p, size: 12),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        for (var week = 0; week < 6; week++)
          Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final n = week * 7 + i - lead + 1;
                      if (n < 1 || n > days) return const SizedBox(height: 42);
                      final d = DateTime(month.year, month.month, n);
                      final past = d.isBefore(first);
                      final selected = inRange(d);
                      final edge = d == from || d == last;
                      return Semantics(
                        button: !past,
                        selected: selected,
                        label: DateFormat.yMMMMEEEEd(locale).format(d),
                        excludeSemantics: true,
                        child: InkWell(
                          onTap: past ? null : () => onDay(d),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            height: 40,
                            margin: const EdgeInsets.all(1),
                            decoration: BoxDecoration(
                              color: edge ? p.primary : (selected ? p.soft : null),
                              borderRadius: BorderRadius.circular(10),
                              border: d == today && !edge ? Border.all(color: p.primary, width: 1.5) : null,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '$n',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: edge ? FontWeight.w700 : FontWeight.w500,
                                color:
                                    edge
                                        ? p.onPrimary
                                        : past
                                        ? p.text2.withValues(alpha: 0.5)
                                        : (selected ? p.softText : p.text),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

/// Fixed-height row for the selected absence period so [label] stays on one
/// line and toggling the reset button never shifts surrounding widgets.
class _PeriodRow extends StatelessWidget {
  const _PeriodRow({required this.label, required this.period, required this.resetTooltip, this.onReset});

  final String label;
  final String period;
  final String resetTooltip;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final reserved = onReset != null ? 60.0 : 12.0;
            final maxLabelWidth = math.max(0.0, constraints.maxWidth - reserved);
            return Row(
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxLabelWidth),
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: p.text),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    period,
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: RdType.meta(p, size: 15),
                  ),
                ),
                if (onReset != null) ...[
                  const SizedBox(width: 4),
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: IconButton(
                      tooltip: resetTooltip,
                      padding: EdgeInsets.zero,
                      style: IconButton.styleFrom(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                      icon: Icon(Icons.cancel_outlined, color: p.text2),
                      onPressed: onReset,
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
