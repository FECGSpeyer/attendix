import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/providers/group_providers.dart';
import '../../../../core/providers/player_providers.dart';
import '../../../../core/providers/statistics_providers.dart' show activePlayersForStatsProvider;
import '../../../../core/providers/tenant_providers.dart' show currentTenantIdProvider;
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/design_theme.dart';
import '../../../../core/utils/statistics_utils.dart' show computeAverageAgePerGroup;
import '../../../../data/models/attendance/attendance.dart';
import '../../../../data/models/instrument/instrument.dart';
import '../../../../l10n/l10n.dart';
import '../../data/providers/stats_providers.dart' show rdStatsGroupsOf, rdStatsPeopleOf;
import '../../data/stats_logic.dart';
import '../../../../core/logic/words.dart';
import '../../../people/presentation/pages/members_page.dart' show rdPercentColor;
import '../../../../shared/widgets/components/components.dart';
import 'stats_fields.dart';
import 'stats_widgets.dart';

part 'stats_tables.dart';

// REDESIGN: the levels Register and Personen of the Auswertung (canvas
// "Auswertung neu gedacht", variant B, Paket 2): Register with their curve,
// persons with their counts and the person sheet, the tables on wide
// screens, Mitglieder and Alter.

/// From this content width the Termine and the Personen are tables.
const double rdStatsTableWidth = 600;

/// Colour of one status in the Auswertung (dots, pills).
Color rdStatsStatusColor(RdPalette p, AttendanceStatus status) => switch (status) {
      AttendanceStatus.present => p.present,
      AttendanceStatus.late || AttendanceStatus.lateExcused => p.late,
      AttendanceStatus.excused => p.excused,
      AttendanceStatus.absent => p.absent,
      _ => p.text2,
    };

RdTone? _tone(AttendanceStatus status) => switch (status) {
      AttendanceStatus.present => RdTone.present,
      AttendanceStatus.late || AttendanceStatus.lateExcused => RdTone.late,
      AttendanceStatus.excused => RdTone.excused,
      AttendanceStatus.absent => RdTone.absent,
      _ => null,
    };

String _statusLabel(AppLocalizations l10n, AttendanceStatus status) => switch (status) {
      AttendanceStatus.present => l10n.commonStatusPresent,
      AttendanceStatus.late || AttendanceStatus.lateExcused => l10n.commonStatusLateShort,
      AttendanceStatus.excused => l10n.commonStatusExcused,
      AttendanceStatus.absent => l10n.commonStatusAbsent,
      _ => l10n.commonStatusNeutral,
    };

/// Percentage in its colour with a fixed width, so the bars and dots of a
/// list end at the same place.
class RdStatsPercent extends StatelessWidget {
  const RdStatsPercent(this.percent, {super.key, this.width = 56});

  final int percent;
  final double width;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return SizedBox(
      width: width,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: Text(
          rdPercent(percent),
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: rdPercentColor(p, percent),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

/// Small curve of a Register: its quote per month, the last month as dot.
class RdStatsSpark extends StatelessWidget {
  const RdStatsSpark({super.key, required this.values});

  final List<int> values;

  @override
  Widget build(BuildContext context) {
    if (values.length < 2) return const SizedBox(width: 56);
    return ExcludeSemantics(
      child: CustomPaint(size: const Size(56, 20), painter: _SparkPainter(values, context.rd.primary)),
    );
  }
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.values, this.color);

  final List<int> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final lo = values.reduce((a, b) => a < b ? a : b) - 4;
    final hi = values.reduce((a, b) => a > b ? a : b) + 4;
    Offset at(int i) => Offset(
          2 + i * (size.width - 4) / (values.length - 1),
          size.height - 2 - (values[i] - lo) / (hi - lo) * (size.height - 4),
        );
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < values.length; i++) {
      path.lineTo(at(i).dx, at(i).dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(at(values.length - 1), 2.4, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.color != color || !_same(old.values, values);

  static bool _same(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// One Register of the Register level: name, people, curve, quote (with
/// optional delta vs previous period) and a progress bar with an optional
/// vertical reference line at the group average ([average]).
class RdStatsRegisterRow extends StatelessWidget {
  const RdStatsRegisterRow({
    super.key,
    required this.group,
    required this.onTap,
    this.average,
    this.delta,
  });

  final RdStatsGroup group;
  final VoidCallback onTap;
  final int? average;
  final int? delta;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final d = delta;
    final deltaText = d == null
        ? null
        : (d > 0 ? '+$d\u00A0%' : (d < 0 ? '−${-d}\u00A0%' : '±0\u00A0%'));
    final deltaLong = d == null
        ? null
        : (d > 0 ? l10n.rdStatsDeltaUpLong(d) : (d < 0 ? l10n.rdStatsDeltaDownLong(-d) : l10n.rdStatsDeltaSameLong));
    final deltaColor = d == null || d == 0 ? p.text2 : (d > 0 ? p.present : p.absent);
    final avg = average?.clamp(0, 100);
    final sparkValues = [for (final (_, v) in group.months) v];

    return RdListRow(
      title: group.group.name,
      subtitle: l10n.commonPersons(group.people),
      footer: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (_, c) => SizedBox(
            height: 10,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: (group.percent / 100).clamp(0.0, 1.0),
                    minHeight: 7,
                    color: rdPercentColor(p, group.percent),
                    backgroundColor: p.track,
                  ),
                ),
                if (avg != null)
                  Positioned(
                    left: (c.maxWidth * (avg / 100) - 1).clamp(0.0, (c.maxWidth - 2).clamp(0.0, double.infinity)),
                    top: 0,
                    bottom: 0,
                    child: Container(width: 2, color: p.text.withValues(alpha: 0.45)),
                  ),
              ],
            ),
          ),
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (sparkValues.length >= 2) ...[
            RdStatsSpark(values: sparkValues),
            const SizedBox(width: 8),
          ],
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              RdStatsPercent(group.percent),
              if (deltaText != null)
                Semantics(
                  label: deltaLong,
                  excludeSemantics: true,
                  child: Text(
                    deltaText,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: deltaColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      onTap: onTap,
    );
  }
}

/// "Viola · 2 abwesend, 1 verspätet" of a person (like the Termine).
String rdStatsPersonLine(AppLocalizations l10n, RdStatsPerson person, Map<int, String> groupName) {
  final c = person.counts;
  final missing = [
    if (c.absent > 0) l10n.rdStatsCountAbsent(c.absent),
    if (c.excused > 0) l10n.rdStatsCountExcused(c.excused),
    if (c.late > 0) l10n.rdStatsCountLate(c.late),
    if (c.open > 0) l10n.rdStatsCountOpen(c.open),
  ];
  return [
    if (groupName[person.person.instrument] case final g?) g,
    missing.isEmpty ? l10n.rdStatsEvents(c.total) : missing.join(', '),
  ].join(' · ');
}

/// One person of the Personen level — styled consistently with Mitglieder
/// (initials avatar, name, summary line, colored tabular percentage).
class RdStatsPersonRow extends StatelessWidget {
  const RdStatsPersonRow({super.key, required this.person, required this.groupName, required this.onTap});

  final RdStatsPerson person;
  final Map<int, String> groupName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = rdPersonName(person.person);
    return RdListRow(
      leading: RdInitials(rdInitialsOf(name.isEmpty ? '?' : name), size: 36),
      title: name,
      subtitle: rdStatsPersonLine(context.l10n, person, groupName),
      trailing: RdStatsPercent(person.percent),
      onTap: onTap,
    );
  }
}

/// Every counted Termin of a person as a dot, oldest first. [max] keeps
/// only the newest ones (table column).
class RdStatsDots extends StatelessWidget {
  const RdStatsDots({super.key, required this.statuses, this.size = 10, this.max});

  final List<AttendanceStatus> statuses;
  final double size;
  final int? max;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final shown = max != null && statuses.length > max! ? statuses.sublist(statuses.length - max!) : statuses;
    return Wrap(
      spacing: size * 0.35,
      runSpacing: size * 0.35,
      children: [
        for (final s in shown)
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(color: rdStatsStatusColor(p, s), shape: BoxShape.circle),
          ),
      ],
    );
  }
}

/// Sheet of one person: quote, every Termin as a dot, the counts and the
/// Termine missed or late with the reason. One action: "Person öffnen".
Future<void> showRdStatsPersonSheet(BuildContext context, RdStatsResult result, RdStatsPerson person, List<Group> groups) {
  final router = GoRouter.of(context);
  return showRdSheet<void>(context, _PersonSheet(result: result, person: person, groups: groups, router: router));
}

class _PersonSheet extends StatelessWidget {
  const _PersonSheet({required this.result, required this.person, required this.groups, required this.router});

  final RdStatsResult result;
  final RdStatsPerson person;
  final List<Group> groups;
  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final id = person.person.id;
    final entries = id == null ? const <(RdStatsEvent, PersonAttendance)>[] : rdStatsPersonEntries(result, id);
    final group = [for (final g in groups) if (g.id == person.person.instrument) g.name].firstOrNull ?? '';
    final c = person.counts;
    final missed = [
      for (final (e, pa) in entries.reversed)
        if (pa.status == AttendanceStatus.absent || pa.status == AttendanceStatus.excused || pa.status == AttendanceStatus.neutral)
          (e, pa),
    ];
    final late = [
      for (final (e, pa) in entries.reversed)
        if (pa.status == AttendanceStatus.late || pa.status == AttendanceStatus.lateExcused) (e, pa),
    ];
    Widget row((RdStatsEvent, PersonAttendance) entry) {
      final (e, pa) = entry;
      final note = (pa.notes ?? '').trim();
      return RdListRow(
        title: '${rdStatsEventTitle(e)} · ${rdStatsDay(e.date)}',
        subtitle: note.isEmpty ? null : note,
        trailing: RdPill(_statusLabel(l10n, pa.status), tone: _tone(pa.status)),
      );
    }

    Widget figure(String label, int value, Color color) => Expanded(
          child: Semantics(
            label: '$label: $value',
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$value', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: color)),
                Text(label, style: RdType.meta(p, size: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        );

    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        Semantics(header: true, child: Text(rdPersonName(person.person), style: RdType.cardTitle(p))),
        const SizedBox(height: 2),
        Text(
          l10n.rdStatsPersonSub(group, rdPercent(person.percent), c.attended, c.total).replaceFirst(RegExp(r'^ · '), ''),
          style: RdType.meta(p, size: 14),
        ),
        const SizedBox(height: 12),
        Semantics(
          label: l10n.rdStatsPersonDots(entries.length),
          child: RdStatsDots(statuses: [for (final (_, pa) in entries) pa.status], size: 12),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            figure(l10n.commonStatusPresent, c.present, p.present),
            figure(l10n.commonStatusLateShort, c.late, p.late),
            figure(l10n.commonStatusExcused, c.excused, p.excused),
            figure(l10n.commonStatusAbsent, c.absent, p.absent),
            if (c.open > 0) figure(l10n.commonStatusNeutral, c.open, p.text2),
          ],
        ),
        if (missed.isEmpty && late.isEmpty) ...[
          const SizedBox(height: 16),
          Text(l10n.rdStatsPersonAllThere, style: RdType.body(p)),
        ],
        if (missed.isNotEmpty) ...[
          const SizedBox(height: 16),
          RdGroupLabel(l10n.rdStatsPersonMissed(missed.length)),
          RdGroupedList(children: [for (final m in missed) row(m)]),
        ],
        if (late.isNotEmpty) ...[
          const SizedBox(height: 16),
          RdGroupLabel(l10n.rdStatsPersonLate(late.length)),
          RdGroupedList(children: [for (final m in late) row(m)]),
        ],
        if (id != null) ...[
          const SizedBox(height: 20),
          RdPrimaryButton(
            label: l10n.rdStatsPersonOpen,
            onPressed: () {
              Navigator.of(context).pop();
              router.push(RedesignRoutes.person(id));
            },
          ),
        ],
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Mitglieder and Alter (Ionic stats)
// -----------------------------------------------------------------------------

/// "Mitglieder": active, paused, left and total (Ionic stats, all
/// Register).
class RdStatsMembersCard extends ConsumerWidget {
  const RdStatsMembersCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final p = context.rd;
    final tenantId = ref.watch(currentTenantIdProvider);
    final current = [
      for (final person in rdStatsPeopleOf(ref.watch(playersProvider), tenantId))
        if (person.left == null || person.left!.isEmpty) person,
    ];
    final left = rdStatsPeopleOf(ref.watch(archivedPlayersProvider), tenantId);
    final active = current.where((x) => !x.paused).length;
    final paused = current.length - active;
    Widget value(int v, Color color) => Text(
          '$v',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: color, fontFeatures: const [FontFeature.tabularFigures()]),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RdGroupLabel(l10n.rdStatsMembers),
        RdGroupedList(
          children: [
            RdListRow(title: l10n.rdStatsMembersActive, trailing: value(active, p.present)),
            RdListRow(title: l10n.rdStatsMembersPaused, trailing: value(paused, p.late)),
            RdListRow(title: l10n.rdStatsMembersLeft, trailing: value(left.length, p.text2)),
            RdListRow(title: l10n.rdStatsMembersTotal, trailing: value(current.length + left.length, p.text)),
          ],
        ),
      ],
    );
  }
}

/// "Alter": active members per decade of age and Ø age per Register
/// (Ionic stats; decades instead of Ionic's three-year steps keep the
/// list short).
class RdStatsAgeCard extends ConsumerWidget {
  const RdStatsAgeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final tenantId = ref.watch(currentTenantIdProvider);
    final players = rdStatsPeopleOf(ref.watch(activePlayersForStatsProvider), tenantId);
    final groups = rdStatsGroups(rdStatsGroupsOf(ref.watch(groupsProvider), tenantId));
    final decades = rdStatsAgeDecades(players, DateTime.now());
    final perGroup = computeAverageAgePerGroup(players, groups);
    if (decades.isEmpty) {
      return RdCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.rdStatsAge, style: RdType.section(p)),
            const SizedBox(height: 6),
            Text(l10n.rdStatsAgeNone, style: RdType.meta(p, size: 14)),
          ],
        ),
      );
    }
    final most = decades.fold<int>(1, (m, d) => d.$2 > m ? d.$2 : m);
    final oldest = perGroup.fold<int>(1, (m, g) => g.avgAge > m ? g.avgAge : m);
    return RdCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.rdStatsAge, style: RdType.section(p)),
          Text(l10n.rdStatsAgeHint, style: RdType.meta(p, size: 13)),
          const SizedBox(height: 10),
          for (final (from, count) in decades)
            RdStatsGroupRow(
              name: l10n.rdStatsAgeBucket(from, from + 9),
              percent: (count * 100 / most).round(),
              valueText: '$count',
            ),
          if (perGroup.length > 1) ...[
            const SizedBox(height: 14),
            Text(l10n.rdStatsAgeAvgGroup(ref.watch(rdGroupKindProvider)), style: RdType.section(p)),
            const SizedBox(height: 10),
            for (final g in perGroup)
              RdStatsGroupRow(
                name: g.name,
                meta: l10n.commonPersons(g.count),
                percent: (g.avgAge * 100 / oldest).round(),
                valueText: l10n.rdStatsAgeYears(g.avgAge),
              ),
          ],
        ],
      ),
    );
  }
}

/// Opens a scrollable sheet with member counts, age distribution, extra fields
/// and organisation stats (data that does not depend on the selected period).
Future<void> showRdStatsStructureSheet(BuildContext context, {required RdStatsFilter filter}) {
  final p = context.rd;
  final l10n = context.l10n;
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: p.bg,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      maxChildSize: 0.95,
      builder: (sheet, controller) => ListView(
        controller: controller,
        padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + MediaQuery.paddingOf(sheet).bottom),
        children: [
          Center(
            child: Container(
              width: 36,
              height: 5,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(color: p.track, borderRadius: BorderRadius.circular(3)),
            ),
          ),
          RdSheetTitle(l10n.rdStatsStructure),
          const RdStatsMembersCard(),
          const SizedBox(height: 16),
          const RdStatsAgeCard(),
          const SizedBox(height: 20),
          RdStatsFieldsCard(filter: filter),
          const SizedBox(height: 20),
          const RdStatsOrganisationCard(),
        ],
      ),
    ),
  );
}

/// Compact entry card on the Personen tab leading to [showRdStatsStructureSheet].
class RdStatsStructureRow extends ConsumerWidget {
  const RdStatsStructureRow({super.key, required this.filter});

  final RdStatsFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final tenantId = ref.watch(currentTenantIdProvider);
    final playersAsync = ref.watch(playersProvider);
    final current = [
      for (final person in rdStatsPeopleOf(playersAsync, tenantId))
        if (person.left == null || person.left!.isEmpty) person,
    ];
    final active = current.where((x) => !x.paused).length;
    final paused = current.length - active;

    final now = DateTime.now();
    var ageSum = 0;
    var ageCount = 0;
    for (final person in current) {
      if (person.paused || (person.birthday ?? '').isEmpty) continue;
      final dob = DateTime.tryParse(person.birthday!);
      if (dob == null) continue;
      var age = now.year - dob.year;
      if (now.month < dob.month || (now.month == dob.month && now.day < dob.day)) age--;
      if (age >= 0 && age < 130) {
        ageSum += age;
        ageCount++;
      }
    }
    final summary = playersAsync.isLoading && current.isEmpty
        ? null
        : [
            l10n.rdStatsStructureSummary(active, paused),
            if (ageCount > 0) 'Ø ${l10n.rdStatsAgeYears((ageSum / ageCount).round())}',
          ].join(' · ');

    return RdGroupedList(
      children: [
        RdListRow(
          key: const Key('rd-stats-structure'),
          leading: const RdRowIcon(Icons.pie_chart_outline),
          title: l10n.rdStatsStructure,
          subtitle: summary,
          onTap: () => showRdStatsStructureSheet(context, filter: filter),
        ),
      ],
    );
  }
}
