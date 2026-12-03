part of 'person_page.dart';

/// Attendance summary card with status tiles and, for the leads, the
/// attendance in the other groups of the organisation.
class _AttendanceCard extends ConsumerWidget {
  const _AttendanceCard({required this.personId, required this.person});

  final int personId;
  final Person person;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final role = ref.watch(effectiveRoleProvider);
    // Like before in "Bearbeiten": only Admins and Verantwortliche, only
    // with an account (the other groups are found by it).
    final appId = person.appId;
    final others = appId != null && (role.isAdmin || role.isResponsible)
        ? ref.watch(otherTenantsProvider(appId)).valueOrNull ?? const <Map<String, dynamic>>[]
        : const <Map<String, dynamic>>[];
    final stats = ref.watch(personAttendanceStatsProvider(personId)).valueOrNull;
    final history = ref.watch(personHistoryProvider(personId)).valueOrNull;
    final seasonStart = DateTime.tryParse(ref.watch(currentTenantProvider)?.seasonStart ?? '');
    final total = (stats?['total'] as int?) ?? 0;
    final attended = (stats?['attended'] as int?) ?? 0;
    // The percentage only counts Termine of types that count for the
    // average, so "von" names the same Termine.
    final counted = (stats?['counted'] as int?) ?? total;
    final percent = (stats?['percentage'] as int?) ?? 0;
    final last = history == null ? const <AttendanceStatus>[] : rdLastStatuses(history);

    return RdCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.redesignPersonAttendance,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: p.text),
                ),
              ),
              Text(
                seasonStart == null
                    ? l10n.redesignPersonOverall
                    : l10n.redesignPersonSinceDate(DateFormat.yMMMd(currentIntlLocale()).format(seasonStart)),
                style: RdType.meta(p, size: 13),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (stats == null)
            const SizedBox(height: 40, child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
          else if (total == 0)
            Text(l10n.redesignPersonNoTermine, style: RdType.meta(p, size: 14))
          else
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 8,
              children: [
                Text(
                  l10n.redesignPersonPercent(percent),
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                    color: rdPercentColor(p, percent),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(l10n.redesignPersonOfTermine(attended, counted), style: RdType.meta(p, size: 14)),
                ),
              ],
            ),
          if (last.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(l10n.redesignPersonLastTermine(last.length), style: RdType.meta(p, size: 13)),
            const SizedBox(height: 6),
            Row(
              children: [
                for (var i = 0; i < 10; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  Expanded(
                    child: i < last.length ? _StatusTile(status: last[i]) : const SizedBox(height: 28),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              style: TextButton.styleFrom(
                foregroundColor: p.link,
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 40),
                textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              onPressed: () => context.push(RedesignRoutes.personHistory(personId)),
              child: Text(l10n.redesignPersonAllTermine),
            ),
          ),
          // The group's name stands on its own (names differ, so no sentence
          // around it).
          if (others.isNotEmpty) ...[
            Divider(height: 17, thickness: 1, color: p.line),
            Text(l10n.redesignPersonFormOtherGroups, style: RdType.meta(p, size: 13)),
            for (final t in others)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    Expanded(child: Text(t['tenantName'] as String? ?? '', style: TextStyle(fontSize: 15, color: p.text))),
                    Text(
                      t['percentage'] == null ? l10n.personNotAvailable : '${t['percentage']} %',
                      style: RdType.meta(p, size: 15),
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

class _StatusTile extends StatelessWidget {
  const _StatusTile({required this.status});

  final AttendanceStatus status;

  @override
  Widget build(BuildContext context) {
    final look = rdStatusLook(context.rd, status);
    return Semantics(
      label: status.label,
      excludeSemantics: true,
      child: Tooltip(
        message: status.label,
        child: Container(
          height: 28,
          decoration: BoxDecoration(color: look.soft, borderRadius: BorderRadius.circular(8)),
          alignment: Alignment.center,
          child: Icon(look.icon, size: 15, color: look.color),
        ),
      ),
    );
  }
}
