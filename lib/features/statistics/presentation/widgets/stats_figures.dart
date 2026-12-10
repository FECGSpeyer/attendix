import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/design_theme.dart';
import '../../../../core/utils/duty_utils.dart' show weekdayShortNames;
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/components/components.dart';
import '../../../today/data/providers/today_providers.dart' show rdEventInfo;
import '../../data/stats_logic.dart';

/// "73 %" with a no-break space, so the sign never wraps on its own.
String rdPercent(int value) => '$value\u00A0%';

/// "Do 16.10." of a Termin.
String rdStatsDay(DateTime date) =>
    '${weekdayShortNames[date.weekday - 1]} ${DateFormat(dateFmt(DateFmtKind.dayMonth)).format(date)}';

/// Title of a Termin in the Auswertung ("Probe" or its own title).
String rdStatsEventTitle(RdStatsEvent e) => rdEventInfo(e.attendance, e.type).title;

/// Hero KPI card for Überblick: combines Ø attendance, delta vs previous
/// period, event & active-member counts, and the status split bar + legend in
/// one balanced card.
class RdStatsHeroCard extends StatelessWidget {
  const RdStatsHeroCard({
    super.key,
    required this.average,
    required this.eventCount,
    required this.activeCount,
    required this.counts,
    this.delta,
  });

  final int average;
  final int eventCount;
  final int activeCount;
  final RdStatsCounts counts;
  final int? delta;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final d = delta;
    final deltaText = d == null
        ? null
        : (d > 0 ? l10n.rdStatsDeltaUp(d) : (d < 0 ? l10n.rdStatsDeltaDown(-d) : l10n.rdStatsDeltaSame));
    final deltaLong = d == null
        ? null
        : (d > 0 ? l10n.rdStatsDeltaUpLong(d) : (d < 0 ? l10n.rdStatsDeltaDownLong(-d) : l10n.rdStatsDeltaSameLong));
    final deltaColor = d == null || d == 0 ? p.text2 : (d > 0 ? p.present : p.absent);

    final leftBlock = Semantics(
      label: ['${l10n.redesignStatsAvg}: ${rdPercent(average)}', if (deltaLong != null) deltaLong].join(', '),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.redesignStatsAvg, style: RdType.meta(p, size: 12.5)),
          const SizedBox(height: 2),
          Text(
            rdPercent(average),
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: p.text,
              height: 1.1,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (deltaText != null) ...[
            const SizedBox(height: 2),
            Text(
              deltaText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: deltaColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ],
      ),
    );

    final rightBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.rdStatsEvents(eventCount),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: p.text,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 3),
        Text(
          '$activeCount ${l10n.redesignStatsMembers}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: RdType.meta(p, size: 13).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ],
    );

    return RdCard(
      key: const Key('rd-stats-hero'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, c) {
              final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;
              if (c.maxWidth < 260 || largeText) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    leftBlock,
                    const SizedBox(height: 10),
                    Divider(height: 1, thickness: 1, color: p.line),
                    const SizedBox(height: 10),
                    rightBlock,
                  ],
                );
              }
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(flex: 3, child: leftBlock),
                    VerticalDivider(width: 24, thickness: 1, color: p.line),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: c.maxWidth * 0.36),
                      child: rightBlock,
                    ),
                  ],
                ),
              );
            },
          ),
          if (counts.total > 0) ...[
            const SizedBox(height: 12),
            RdStatsSplitBar(counts: counts),
            const SizedBox(height: 8),
            ExcludeSemantics(
              child: Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  for (final (label, n, color) in rdStatsSplit(context, counts))
                    if (n > 0)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              '$label ${rdPercent(_share(n, counts.total))}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: RdType.meta(p, size: 12),
                            ),
                          ),
                        ],
                      ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Column chart, one bar per Termin (oldest left), with 100 % / 50 % reference
/// lines and an optional horizontal average marker ([average]). The weakest
/// bar is highlighted in [RdPalette.absent] when it is strictly below the best.
class RdStatsBars extends StatelessWidget {
  const RdStatsBars({super.key, required this.events, required this.onTap, this.average});

  final List<RdStatsEvent> events;
  final ValueChanged<RdStatsEvent> onTap;
  final int? average;

  static const _chartHeight = 144.0;
  static const _axisWidth = 36.0;

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) return const SizedBox.shrink();
    final p = context.rd;
    final l10n = context.l10n;
    final textScale = MediaQuery.textScalerOf(context).scale(10) / 10;
    var lowest = 0;
    var highest = 0;
    for (var i = 1; i < events.length; i++) {
      if (events[i].percent < events[lowest].percent) lowest = i;
      if (events[i].percent > events[highest].percent) highest = i;
    }
    final markLowest = events.length > 1 && events[lowest].percent < events[highest].percent;
    final avg = average?.clamp(0, 100);
    String label(RdStatsEvent e) => l10n.rdStatsBar(rdStatsDay(e.date), rdStatsEventTitle(e), e.percent);

    Widget gridLine(String text, {required double bottom}) => Positioned(
      left: 0,
      right: 0,
      bottom: bottom,
      child: ExcludeSemantics(
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.centerLeft,
          children: [
            Positioned(
              left: 0,
              width: _axisWidth - 4,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(text, style: RdType.meta(p, size: 10), maxLines: 1, softWrap: false),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: _axisWidth),
              child: Container(height: 1, color: p.line.withValues(alpha: 0.65)),
            ),
          ],
        ),
      ),
    );

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.only(top: (6 * textScale).clamp(6.0, 14.0)),
          child: SizedBox(
            height: _chartHeight,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                gridLine(rdPercent(100), bottom: _chartHeight - 1),
                gridLine(rdPercent(50), bottom: _chartHeight * 0.5 - 0.5),
                Positioned.fill(
                  left: _axisWidth,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < events.length; i++)
                        Expanded(
                          child: Semantics(
                            button: true,
                            label: label(events[i]),
                            onTap: () => onTap(events[i]),
                            excludeSemantics: true,
                            child: Tooltip(
                              message: label(events[i]),
                              excludeFromSemantics: true,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => onTap(events[i]),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 1.5),
                                  child: FractionallySizedBox(
                                    heightFactor: (events[i].percent / 100).clamp(0.02, 1.0),
                                    alignment: Alignment.bottomCenter,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: markLowest && i == lowest ? p.absent.withValues(alpha: 0.8) : p.primary,
                                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (avg != null && events.length >= 2)
                  Positioned.fill(
                    left: _axisWidth,
                    child: IgnorePointer(
                      child: ExcludeSemantics(
                        child: Align(
                          alignment: Alignment(0, (1 - 2 * (avg / 100)).clamp(-0.92, 0.92)),
                          child: Row(
                            children: [
                              Expanded(child: Container(height: 1.5, color: p.text.withValues(alpha: 0.4))),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                decoration: BoxDecoration(
                                  color: p.surface,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: p.line),
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'Ø ${rdPercent(avg)}',
                                    maxLines: 1,
                                    softWrap: false,
                                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: p.text),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Divider(height: 1, thickness: 1, color: p.line),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(left: _axisWidth),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(rdStatsDay(events.first.date), maxLines: 1, style: RdType.meta(p, size: 11)),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(rdStatsDay(events.last.date), maxLines: 1, style: RdType.meta(p, size: 11)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Segments of [counts] in the order Anwesend, Verspätet, Entschuldigt,
/// Abwesend, Neutral.
List<(String, int, Color)> rdStatsSplit(BuildContext context, RdStatsCounts counts) {
  final p = context.rd;
  final l10n = context.l10n;
  return [
    (l10n.commonStatusPresent, counts.present, p.present),
    (l10n.commonStatusLateShort, counts.late, p.late),
    (l10n.commonStatusExcused, counts.excused, p.excused),
    (l10n.commonStatusAbsent, counts.absent, p.absent),
    (l10n.commonStatusNeutral, counts.open, p.text2),
  ];
}

/// Thin bar with the share of each status of [counts].
class RdStatsSplitBar extends StatelessWidget {
  const RdStatsSplitBar({super.key, required this.counts});

  final RdStatsCounts counts;

  @override
  Widget build(BuildContext context) {
    final split = rdStatsSplit(context, counts);
    return RdStatusBar(
      segments: [for (final (_, n, color) in split) RdBarSegment(n, color)],
      total: counts.total,
      semanticLabel: [
        for (final (label, n, _) in split)
          if (n > 0) '$label ${rdPercent(_share(n, counts.total))}',
      ].join(', '),
    );
  }
}

int _share(int n, int total) => total == 0 ? 0 : (n * 100 / total).round();
