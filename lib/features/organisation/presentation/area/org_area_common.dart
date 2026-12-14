import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/providers/plan_providers.dart' show OrgPlanEntry;
import '../../../../core/services/org_calendar_pdf.dart' show kOrgAreaGroupColorValues;
import '../../../../core/theme/design_theme.dart';
import '../../../../data/models/org_area/org_area.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/components/components.dart';
import '../pages/org_plans_page.dart' show openOrgPlanEntry;

/// Colour of a group in the Bereich „Organisation“ (by group position).
/// Used for dots and tints; text next to it uses the palette's text colour.
Color orgAreaGroupColor(int colorIndex) =>
    Color(kOrgAreaGroupColorValues[colorIndex % kOrgAreaGroupColorValues.length]);

/// Group of [tenantId] in [groups] (null when unknown).
OrgAreaGroup? orgAreaGroupOf(List<OrgAreaGroup> groups, int tenantId) {
  for (final g in groups) {
    if (g.id == tenantId) return g;
  }
  return null;
}

/// Small coloured dot of a group.
class OrgAreaDot extends StatelessWidget {
  const OrgAreaDot(this.color, {super.key, this.size = 10});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      );
}

/// Group chip: tinted background, dot and the group name.
class OrgAreaGroupChip extends StatelessWidget {
  const OrgAreaGroupChip(this.group, {super.key});

  final OrgAreaGroup group;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final color = orgAreaGroupColor(group.colorIndex);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          OrgAreaDot(color, size: 8),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              group.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.text),
            ),
          ),
        ],
      ),
    );
  }
}

/// "09:30–11:30 · 11 Punkte" (or "Ganztägig", "Kein Ablauf").
String orgAreaEventMeta(BuildContext context, OrgAreaEvent e) {
  final l10n = context.l10n;
  final time = e.allDay ? l10n.orgAreaAllDay : e.timeRange;
  final plan = e.hasPlan ? l10n.orgAreaPlanPoints(e.planPoints) : l10n.orgAreaNoPlan;
  return [if (time.isNotEmpty) time, plan].join(' · ');
}

/// "Mi, 16.12." in the app language.
String orgAreaShortDay(DateTime d) =>
    '${DateFormat.E(currentIntlLocale()).format(d)}, ${DateFormat('dd.MM.').format(d)}';

/// Opens a Termin of the organisation: with an Ablaufplan in the plan
/// viewer (read only), else a short info sheet.
Future<void> openOrgAreaEvent(
  BuildContext context, {
  required OrgAreaEvent event,
  required OrgAreaGroup? group,
  required String orgName,
  required String backLabel,
}) {
  if (event.hasPlan) {
    return openOrgPlanEntry(
      context,
      OrgPlanEntry.attendance(event.toPlanAttendance(tenantName: group?.name)),
      backLabel: backLabel,
      orgName: orgName,
    );
  }
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.rd.bg,
    builder: (ctx) => RdSheetCap(child: _OrgAreaEventSheet(event: event, group: group)),
  );
}

class _OrgAreaEventSheet extends StatelessWidget {
  const _OrgAreaEventSheet({required this.event, required this.group});

  final OrgAreaEvent event;
  final OrgAreaGroup? group;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final date = DateFormat.yMMMMEEEEd(currentIntlLocale()).format(event.date);
    final time = event.allDay ? l10n.orgAreaAllDay : event.timeRange;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (group != null) OrgAreaGroupChip(group!),
            const SizedBox(height: 10),
            Semantics(header: true, child: Text(event.title, style: RdType.cardTitle(p))),
            const SizedBox(height: 6),
            Text([date, if (time.isNotEmpty) time].join(' · '), style: RdType.meta(p)),
            if ((event.place ?? '').isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(event.place!, style: RdType.meta(p)),
            ],
            const SizedBox(height: 16),
            RdHintBox(l10n.orgAreaNoPlanHint),
          ],
        ),
      ),
    );
  }
}

/// One Termin row: title, group chip, time and Ablauf points, chevron.
class OrgAreaEventTile extends StatelessWidget {
  const OrgAreaEventTile({
    super.key,
    required this.event,
    required this.group,
    required this.onTap,
    this.showDate = false,
    this.dimmed = false,
  });

  final OrgAreaEvent event;
  final OrgAreaGroup? group;
  final VoidCallback onTap;

  /// Weekday + day in a box on the left (list views).
  final bool showDate;

  /// Past Termine in the month list.
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final locale = currentIntlLocale();
    return Opacity(
      opacity: dimmed ? 0.55 : 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                if (showDate) ...[
                  SizedBox(
                    width: 40,
                    child: Column(
                      children: [
                        Text(DateFormat.E(locale).format(event.date),
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.text2)),
                        Text('${event.date.day}',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: p.text)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.text),
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (group != null) OrgAreaGroupChip(group!),
                          Text(orgAreaEventMeta(context, event), style: RdType.meta(p, size: 13)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right, size: 20, color: p.text2),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Loading / error / empty states of the organisation pages.
class OrgAreaInfo extends StatelessWidget {
  const OrgAreaInfo({super.key, required this.text, this.loading = false, this.onRetry});

  final String text;
  final bool loading;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    return RdCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (loading) ...[
                const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                const SizedBox(width: 12),
              ],
              Expanded(child: Text(text, style: RdType.meta(p))),
            ],
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            RdOutlineButton(label: l10n.redesignCommonRetry, onPressed: onRetry),
          ],
        ],
      ),
    );
  }
}
