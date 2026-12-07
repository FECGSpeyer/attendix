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
import '../../../../../core/providers/attendance_type_providers.dart';
import '../../../../../core/utils/duty_utils.dart' show weekdayLongNames, weekdayShortNames;
import '../../../../../data/models/attendance/attendance.dart' show AttendanceType;
import '../../../../../shared/widgets/adaptive/adaptive.dart' show showAppDatePicker;
import '../../../../duty/presentation/pages/unavailability_page.dart' show saveWeeklyAbsence;
import '../../../../people/presentation/widgets/pause_person_sheet.dart' show PauseInput;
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

/// What the "Abwesenheit" sheet can return besides [AbsenceInput]
/// (Entschuldigt in a period) and [PauseInput] (Pausieren): a rule for
/// fixed weekdays ("Jede Woche", stored as "Regelmäßig verhindert").
class WeeklyAbsenceInput {
  const WeeklyAbsenceInput({
    required this.weekdays,
    required this.typeIds,
    required this.reason,
    this.validUntil,
  });

  /// ISO weekdays (1 = Monday).
  final List<int> weekdays;

  /// Terminarten the rule is for; empty = all.
  final List<String> typeIds;
  final String reason;

  /// YYYY-MM-DD, null = unbefristet.
  final String? validUntil;
}

/// The "Wie zählt das?" suggestion: Pausieren without an end date or
/// for 4 weeks and more, else Entschuldigt.
bool rdSuggestPause({required bool openEnd, DateTime? from, DateTime? until}) {
  if (openEnd) return true;
  if (from == null || until == null) return false;
  return until.difference(from).inDays >= 27;
}

/// "Abwesenheit" for the signed-in member (Ich, Termine): "Einmal" (a
/// period, Entschuldigt or – with [canSelfPause] – Pausieren) and "Jede
/// Woche" (fixed weekdays). [canReport] is the right to enter absences.
/// Saves through the self-service writes (same messages as before).
Future<void> showRdAbsenceSheet(
  BuildContext context,
  WidgetRef ref,
  Person player, {
  required bool canSelfPause,
  bool canReport = true,
}) async {
  final result = await showModalBottomSheet<Object>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: context.rd.bg,
    builder: (_) => _AbsenceSheet(allowExcuse: canReport, allowWeekly: canReport, allowPause: canSelfPause),
  );
  if (!context.mounted) return;
  switch (result) {
    // Own duties are Termine like the others here (rdSignoutDataProvider).
    case AbsenceInput input:
      await saveSelfServiceAbsence(context, ref, player, input, useDutyView: false);
    case PauseInput input:
      await selfServicePause(context, ref, player, input: input);
    case WeeklyAbsenceInput input:
      if (player.id != null) await saveWeeklyAbsence(context, ref, personId: player.id!, input: input);
  }
}

/// The same sheet when the leadership enters an absence for someone else
/// ("Abwesenheit für Lea"). [allowExcuse] also allows "Jede Woche",
/// [allowPause] the answer Pausieren (also with a start in the past).
/// Returns [AbsenceInput], [PauseInput], [WeeklyAbsenceInput] or null; the
/// caller saves it for [personId].
Future<Object?> showRdAbsenceInputSheet(
  BuildContext context, {
  required int personId,
  required String title,
  required String firstName,
  bool allowExcuse = true,
  bool allowPause = false,
}) {
  return showModalBottomSheet<Object>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: context.rd.bg,
    builder:
        (_) => _AbsenceSheet(
          personId: personId,
          title: title,
          firstName: firstName,
          allowExcuse: allowExcuse,
          allowWeekly: allowExcuse,
          allowPause: allowPause,
        ),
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

class _AbsenceSheet extends ConsumerStatefulWidget {
  const _AbsenceSheet({
    required this.allowExcuse,
    required this.allowWeekly,
    required this.allowPause,
    this.personId,
    this.title,
    this.firstName,
  });

  final bool allowExcuse;
  final bool allowWeekly;
  final bool allowPause;

  /// Someone else (leadership): their Termine, [title] and [firstName].
  final int? personId;
  final String? title;
  final String? firstName;

  @override
  ConsumerState<_AbsenceSheet> createState() => _AbsenceSheetState();
}

class _AbsenceSheetState extends ConsumerState<_AbsenceSheet> {
  bool _weekly = false;
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _from;
  DateTime? _until;
  bool _openEnd = false;

  /// "Wie zählt das?" as chosen; null = the suggestion ([rdSuggestPause]).
  bool? _pauseChoice;
  final _reason = TextEditingController();

  // "Jede Woche"
  final List<int> _weekdays = [];
  final List<String> _typeIds = [];
  DateTime? _validUntil;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  bool get _forOther => widget.personId != null;

  static String _iso(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  /// Start of the period; "Ohne Enddatum" without a tapped day starts today.
  DateTime? get _start => _from ?? (_openEnd ? _today : null);

  /// A pause starts now: the leadership may also start it in the past.
  bool get _pausePossible {
    if (!widget.allowPause) return false;
    final start = _start;
    if (start == null) return true;
    return _forOther ? !start.isAfter(_today) : start == _today;
  }

  bool get _excusePossible => widget.allowExcuse && !_openEnd;

  bool get _isPause {
    if (!_pausePossible) return false;
    if (!_excusePossible) return true;
    return _pauseChoice ?? rdSuggestPause(openEnd: _openEnd, from: _from, until: _until);
  }

  String get _name => (widget.firstName ?? '').trim();

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final tenant = ref.watch(currentTenantProvider);
    final reasons = EventListUtils.absenceReasonsOf(tenant?.absenceReasons);
    final showTabs = widget.allowWeekly && (widget.allowExcuse || widget.allowPause);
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
                  if (showTabs) ...[
                    const SizedBox(height: 14),
                    RdSegmented<bool>(
                      values: const [false, true],
                      selected: _weekly,
                      labelOf: (weekly) => weekly ? l10n.redesignAbsenceWeekly : l10n.redesignAbsenceOnce,
                      onChanged: (v) => setState(() => _weekly = v),
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (_weekly) ..._weeklyChildren(context, reasons) else ..._onceChildren(context, reasons),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _reasonField(BuildContext context, List<String> reasons) {
    final p = context.rd;
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
      ],
    );
  }

  List<Widget> _onceChildren(BuildContext context, List<String> reasons) {
    final l10n = context.l10n;
    final locale = currentIntlLocale();
    final from = _from;
    final until = _openEnd ? null : _until;
    final start = _start;
    String day(DateTime d) => DateFormat.MMMd(locale).format(d);
    final period =
        _openEnd
            ? l10n.redesignAbsenceFrom(day(start!))
            : from == null
            ? l10n.redesignAbsenceChooseStart
            : until == null
            ? '${day(from)} · ${l10n.redesignAbsenceChooseEnd}'
            : '${day(from)} – ${day(until)}';
    final pause = _isPause;
    final both = widget.allowPause && widget.allowExcuse;
    final reason = _reason.text.trim();
    final valid =
        reason.isNotEmpty &&
        (pause ? _pausePossible && (_openEnd || (from != null && until != null)) : _excusePossible && from != null && until != null);

    return [
      RdCard(
        padding: const EdgeInsets.all(12),
        child: _MonthGrid(
          month: _month,
          from: from,
          until: until,
          // Someone else: also a period that already started, from last
          // year on (like the old input and the old pause "Ab").
          firstDay: _forOther ? DateTime(DateTime.now().year - 1) : null,
          onMonth: (m) => setState(() => _month = m),
          onDay:
              (d) => setState(() {
                if (_openEnd) {
                  _from = d;
                  _until = null;
                  return;
                }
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
          if (widget.allowPause)
            RdSwitchRow(
              key: const Key('rd-absence-open-end'),
              title: l10n.redesignAbsenceOpenEnd,
              value: _openEnd,
              onChanged: (v) => setState(() => _openEnd = v),
            ),
        ],
      ),
      const SizedBox(height: 14),
      _reasonField(context, reasons),
      if (both) ...[
        const SizedBox(height: 14),
        RdGroupLabel(l10n.redesignAbsenceCounts),
        RdGroupedList(
          children: [
            for (final asPause in const [false, true])
              _countsRow(context, asPause: asPause, selected: pause == asPause),
          ],
        ),
      ] else if (!_pausePossible && !_excusePossible) ...[
        // Only Pausieren may be entered here, and not for later.
        const SizedBox(height: 14),
        RdHintBox(_forOther ? l10n.redesignAbsencePauseNotLater : l10n.redesignAbsencePauseToday),
      ],
      if (!pause) ..._affected(context, from, until),
      // The old pause sheet's hint: a start in the past, an end date.
      if (pause && _forOther) ...[const SizedBox(height: 14), RdHintBox(l10n.rdPeoplePauseHint)],
      const SizedBox(height: 18),
      RdPrimaryButton(
        key: const Key('rd-absence-submit'),
        label:
            pause
                ? (_forOther && _name.isNotEmpty ? l10n.rdPeoplePauseTitle(_name) : l10n.redesignAbsencePause)
                : l10n.redesignAbsenceSubmit,
        icon: pause ? Icons.pause_circle_outline : null,
        onPressed: !valid ? null : () => Navigator.of(context).pop(_onceResult(pause, reason)),
      ),
    ];
  }

  Object _onceResult(bool pause, String reason) {
    if (!pause) return AbsenceInput(reason: reason, fromDate: _iso(_from!), untilDate: _iso(_until!));
    final start = _start!;
    // A pause ends on the day after the last absent day ("pausiert bis" is
    // the day the person is back).
    final back = _openEnd || _until == null ? null : DateTime(_until!.year, _until!.month, _until!.day + 1);
    return PauseInput(reason: reason, from: start == _today ? null : start, until: back);
  }

  Widget _countsRow(BuildContext context, {required bool asPause, required bool selected}) {
    final p = context.rd;
    final l10n = context.l10n;
    final enabled = asPause ? _pausePossible : _excusePossible;
    final String text;
    if (!enabled) {
      text = asPause
          ? (_forOther ? l10n.redesignAbsencePauseNotLater : l10n.redesignAbsencePauseToday)
          : l10n.redesignAbsenceNeedsEnd;
    } else if (asPause) {
      text = _forOther ? l10n.redesignAbsencePauseOther(_name) : l10n.redesignAbsencePauseSelf;
    } else {
      text = _forOther ? l10n.redesignAbsenceExcusedOther(_name) : l10n.redesignAbsenceExcusedSelf;
    }
    return RdListRow(
      key: Key(asPause ? 'rd-absence-as-pause' : 'rd-absence-as-excused'),
      title: asPause ? l10n.redesignAbsencePause : l10n.redesignAbsenceExcused,
      subtitle: text,
      titleColor: enabled ? null : p.text2,
      leading: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_off,
        color: selected ? p.primary : p.softText,
      ),
      showChevron: false,
      onTap: !enabled ? null : () => setState(() => _pauseChoice = asPause),
    );
  }

  /// "Das betrifft N Termine" for Entschuldigt.
  List<Widget> _affected(BuildContext context, DateTime? from, DateTime? until) {
    final p = context.rd;
    final l10n = context.l10n;
    final locale = currentIntlLocale();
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
    if (affected == null) return const [];
    return [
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
    ];
  }

  List<Widget> _weeklyChildren(BuildContext context, List<String> reasons) {
    final p = context.rd;
    final l10n = context.l10n;
    final short = weekdayShortNames;
    final long = weekdayLongNames;
    final types =
        (ref.watch(attendanceTypesProvider).valueOrNull ?? const <AttendanceType>[])
            .where((t) => t.visible && t.id != null)
            .toList();
    final until = _validUntil;
    return [
      RdGroupLabel(l10n.redesignAbsenceWeekdays),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var day = 1; day <= 7; day++)
            RdChoiceChip(
              label: short[day - 1],
              semanticLabel: long[day - 1],
              selected: _weekdays.contains(day),
              onTap:
                  () => setState(() {
                    _weekdays.contains(day) ? _weekdays.remove(day) : _weekdays.add(day);
                    _weekdays.sort();
                  }),
            ),
        ],
      ),
      const SizedBox(height: 14),
      RdGroupLabel(l10n.redesignAbsenceWeeklyTermine),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          // No selection = all Terminarten (like "Regelmäßig verhindert").
          RdChoiceChip(
            label: l10n.redesignUnavailabilityAll,
            selected: _typeIds.isEmpty,
            onTap: () => setState(_typeIds.clear),
          ),
          for (final t in types)
            RdChoiceChip(
              label: t.name,
              selected: _typeIds.contains(t.id),
              onTap: () => setState(() => _typeIds.remove(t.id) ? null : _typeIds.add(t.id!)),
            ),
        ],
      ),
      const SizedBox(height: 14),
      _reasonField(context, reasons),
      const SizedBox(height: 14),
      RdGroupedList(
        children: [
          RdListRow(
            key: const Key('rd-absence-valid-until'),
            title: l10n.redesignUnavailabilityUntil,
            value:
                until == null
                    ? l10n.redesignUnavailabilityUnlimited
                    : DateFormat.yMMMd(currentIntlLocale()).format(until),
            trailing:
                until == null
                    ? null
                    : IconButton(
                      tooltip: l10n.commonRemove,
                      icon: Icon(Icons.cancel_outlined, color: p.text2),
                      onPressed: () => setState(() => _validUntil = null),
                    ),
            onTap: () async {
              final picked = await showAppDatePicker(
                context: context,
                initialDate: _validUntil ?? _today.add(const Duration(days: 90)),
                firstDate: _today,
                lastDate: DateTime(_today.year + 10),
              );
              if (picked != null && mounted) setState(() => _validUntil = picked);
            },
          ),
        ],
      ),
      const SizedBox(height: 14),
      RdHintBox(_forOther ? l10n.redesignAbsenceWeeklyInfoOther(_name) : l10n.redesignAbsenceWeeklyInfoSelf),
      const SizedBox(height: 18),
      RdPrimaryButton(
        key: const Key('rd-absence-weekly-submit'),
        label: l10n.redesignAbsenceSubmit,
        onPressed:
            _weekdays.isEmpty
                ? null
                : () => Navigator.of(context).pop(
                  WeeklyAbsenceInput(
                    weekdays: List.of(_weekdays),
                    typeIds: List.of(_typeIds),
                    reason: _reason.text.trim(),
                    validUntil: until == null ? null : _iso(until),
                  ),
                ),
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
