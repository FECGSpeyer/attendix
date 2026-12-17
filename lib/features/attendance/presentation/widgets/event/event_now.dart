import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../../core/theme/design_theme.dart';
import '../../../../../core/utils/plan_utils.dart';
import '../../../../../data/models/attendance/attendance.dart';
import '../../../../../data/models/plan/plan.dart';
import '../../../../../l10n/l10n.dart';
import '../../../../planning/presentation/attendance_plan_viewer.dart';
import '../../../../../shared/widgets/components/components.dart';

/// REDESIGN (concept "Termin-Bereich neu", Schritt 2): the Ablauf of a
/// Termin in the page itself: "Jetzt im Ablauf" while it runs, the
/// timeline in the Programm tab and the Programm summary in the Überblick.

/// The Ablaufplan of [attendance]; null without entries.
Plan? rdPlanOf(Attendance attendance) => attendanceHasPlan(attendance) ? rdPlanFromJson(attendance.plan) : null;

/// [json] as a Plan; null when it has no rows or does not parse.
Plan? rdPlanFromJson(Map<String, dynamic>? json) {
  if (json == null) return null;
  try {
    final plan = Plan.fromJson(json);
    return plan.fields.isEmpty ? null : plan;
  } catch (_) {
    return null;
  }
}

/// One timed row of the Ablauf (notes and block heads take no time).
typedef RdPlanSlot = ({int index, PlanField field, DateTime start, DateTime end});

/// Timed rows of [plan] for a Termin starting on [day] (a plan for a later
/// day of a multi-day Termin starts on that day); empty without a start
/// time.
List<RdPlanSlot> rdPlanSlots(DateTime? day, Plan plan) {
  final planDay = day == null ? null : DateTime(day.year, day.month, day.day + (plan.day ?? 0));
  final start = PlanUtils.planStart(planDay, plan.time);
  if (start == null) return const [];
  final slots = <RdPlanSlot>[];
  var t = start;
  for (var i = 0; i < plan.fields.length; i++) {
    final f = plan.fields[i];
    if (PlanUtils.isGroupHead(f) || PlanUtils.isAgendaPlaceholder(f)) continue;
    final minutes = PlanUtils.minutesOf(f);
    final end = t.add(Duration(minutes: minutes));
    if (!PlanUtils.isNote(f)) slots.add((index: i, field: f, start: t, end: end));
    t = end;
  }
  return slots;
}

/// End of [plan] ("17:35"); empty without a start time.
String rdPlanEnd(Plan plan) => PlanUtils.computeEnd(plan.time, plan.fields);

/// The Ablauf [plan] (the Termin's stored `plan`) moved along with the
/// Termin's Beginn from [oldStart] to [newStart] ('HH:mm'): only an Ablauf
/// that began exactly at the old Beginn is tied to it; any other start was
/// set on purpose (e.g. Einsingen before the Termin) and stays. Null when
/// there is nothing to move.
Map<String, dynamic>? rdPlanMovedWithStart(
  Map<String, dynamic>? plan, {
  required String? oldStart,
  required String? newStart,
}) {
  final parsed = rdPlanFromJson(plan);
  if (parsed == null) return null;
  final from = PlanUtils.parseTimeToMinutes(oldStart);
  final to = PlanUtils.parseTimeToMinutes(newStart);
  if (from == null || to == null || from == to) return null;
  if (PlanUtils.parseTimeToMinutes(parsed.time) != from) return null;
  final hm = PlanUtils.formatMinutes(to);
  // An ISO start keeps its day.
  final stored = parsed.time.trim();
  final time = stored.contains('T') ? '${stored.substring(0, stored.indexOf('T'))}T$hm' : hm;
  return {...plan!, 'time': time, 'end': PlanUtils.computeEndIso(time, parsed.fields)};
}

/// Minutes the Ablauf leaves free before the end of a one-day Termin with
/// times ("20 Min frei"); null when it fills the Termin, runs over or the
/// times are missing.
int? rdPlanFreeMinutes(Plan plan, ({DateTime start, DateTime end, bool hasTime})? span) {
  if (span == null || !span.hasTime) return null;
  final start = PlanUtils.parseTimeToMinutes(plan.time);
  if (start == null || plan.fields.isEmpty) return null;
  final end = start + PlanUtils.totalMinutes(plan.fields);
  final day = span.start;
  final eventEnd = span.end;
  if (eventEnd.year != day.year || eventEnd.month != day.month || eventEnd.day != day.day) return null;
  final free = eventEnd.hour * 60 + eventEnd.minute - end;
  return free >= 5 ? free : null;
}

String _hm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// Rebuilds once a minute (the current Ablauf row moves on).
mixin _MinuteTicker<T extends StatefulWidget> on State<T> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

/// The row of [plan] running at [now], or null.
RdPlanSlot? rdCurrentPlanSlot(DateTime? day, Plan plan, {DateTime? now}) {
  final current = now ?? DateTime.now();
  for (final s in rdPlanSlots(day, plan)) {
    if (!current.isBefore(s.start) && current.isBefore(s.end)) return s;
  }
  return null;
}

/// "Jetzt im Ablauf · bis 20:05", the current row, "Danach: 20:05 Gloria".
/// Nothing outside the Ablauf's time. [action] adds a button for the
/// current row (members: "Deine Noten öffnen").
class RdPlanNow extends StatefulWidget {
  const RdPlanNow({super.key, required this.day, required this.plan, this.action, this.now});

  /// The Termin day.
  final DateTime? day;
  final Plan plan;
  final Widget? Function(RdPlanSlot current)? action;

  /// For tests.
  final DateTime? now;

  @override
  State<RdPlanNow> createState() => _RdPlanNowState();
}

class _RdPlanNowState extends State<RdPlanNow> with _MinuteTicker {
  @override
  Widget build(BuildContext context) {
    final slots = rdPlanSlots(widget.day, widget.plan);
    final now = widget.now ?? DateTime.now();
    final current = slots.indexWhere((s) => !now.isBefore(s.start) && now.isBefore(s.end));
    if (current < 0) return const SizedBox.shrink();
    final p = context.rd;
    final l10n = context.l10n;
    final slot = slots[current];
    final next = slots.skip(current + 1).take(2).toList();
    return Container(
      key: const Key('rd-plan-now'),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(color: p.soft, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.redesignEventNowInPlan(_hm(slot.end)).toUpperCase(),
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.6, color: p.text2),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              if (slot.field.songId != null) ...[
                Icon(Icons.music_note_outlined, size: 20, color: p.primary),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  slot.field.name,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: p.text),
                ),
              ),
            ],
          ),
          if (widget.action?.call(slot) case final action?) ...[
            const SizedBox(height: 12),
            action,
          ],
          if (next.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              l10n.redesignEventNextInPlan([for (final n in next) '${_hm(n.start)} ${n.field.name}'].join(' · ')),
              style: RdType.meta(p, size: 13),
            ),
          ],
        ],
      ),
    );
  }
}

/// The Ablauf as a list (Reiter Programm): time, row, minutes; Programmblock
/// heads as small headings. On the Termin day the past rows are grey and
/// the current one is marked "jetzt". With [limit] only the first rows
/// (without headings) and "und 6 weitere Punkte".
class RdPlanTimeline extends StatefulWidget {
  const RdPlanTimeline({super.key, required this.day, required this.plan, this.limit, this.now});

  /// The Termin day.
  final DateTime? day;
  final Plan plan;
  final int? limit;

  /// For tests.
  final DateTime? now;

  @override
  State<RdPlanTimeline> createState() => _RdPlanTimelineState();
}

class _RdPlanTimelineState extends State<RdPlanTimeline> with _MinuteTicker {
  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final plan = widget.plan;
    final fields = plan.fields;
    final startMinutes = PlanUtils.parseTimeToMinutes(plan.time);
    final slots = {for (final s in rdPlanSlots(widget.day, plan)) s.index: s};
    final now = widget.now ?? DateTime.now();
    final limit = widget.limit;
    final rows = <Widget>[];
    var shown = 0;
    var hidden = 0;
    for (var i = 0; i < fields.length; i++) {
      final f = fields[i];
      if (PlanUtils.isAgendaPlaceholder(f)) continue;
      if (limit != null) {
        if (PlanUtils.isGroupHead(f)) continue;
        if (shown >= limit) {
          if (!PlanUtils.isNote(f)) hidden++;
          continue;
        }
        shown++;
      }
      if (PlanUtils.isGroupHead(f)) {
        rows.add(Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          // A block of the Ablauf, not a section of the page: normal case
          // on the card, no band.
          child: Text(
            f.name,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.text2),
          ),
        ));
        continue;
      }
      final note = PlanUtils.isNote(f);
      final slot = slots[i];
      final past = slot != null && !now.isBefore(slot.end);
      final current = slot != null && !past && !now.isBefore(slot.start);
      final minutes = PlanUtils.minutesOf(f);
      final time = startMinutes == null || note ? '' : PlanUtils.formatMinutes(PlanUtils.startMinutesAt(startMinutes, fields, i));
      final color = past ? p.text2 : p.text;
      rows.add(Container(
        constraints: const BoxConstraints(minHeight: 42),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: current
            ? BoxDecoration(color: p.soft, border: Border(left: BorderSide(color: p.primary, width: 3)))
            : null,
        child: Row(
          children: [
            SizedBox(
              // Grows with the text size: "17:50" stays on one line.
              width: MediaQuery.textScalerOf(context).scale(46),
              child: Text(
                time,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: color,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(width: 8),
            if (f.songId != null) ...[
              Icon(Icons.music_note_outlined, size: 16, color: past ? p.text2 : p.primary),
              const SizedBox(width: 6),
            ],
            Expanded(
              child: Text(
                f.name,
                style: TextStyle(
                  fontSize: 15,
                  color: color,
                  fontStyle: note ? FontStyle.italic : null,
                  fontWeight: current ? FontWeight.w600 : null,
                ),
              ),
            ),
            if (current)
              RdPill(l10n.redesignEventPlanNowPill, tone: RdTone.present)
            else if (!note && minutes > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: p.track, borderRadius: BorderRadius.circular(999)),
                child: Text(
                  l10n.redesignEventPlanMinutes(minutes),
                  style: TextStyle(fontSize: 12, color: p.text2, fontFeatures: const [FontFeature.tabularFigures()]),
                ),
              ),
          ],
        ),
      ));
    }
    if (hidden > 0) {
      rows.add(Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: Text(l10n.redesignOwnPlanMore(hidden), style: RdType.meta(p, size: 14)),
      ));
    }
    return RdCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(p.cardRadius),
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) Divider(height: 1, thickness: 1, color: p.line),
              rows[i],
            ],
          ],
        ),
      ),
    );
  }
}
