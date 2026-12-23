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

/// "Historie": what happened with the person (paused, note changed, talked
/// to, archived, moved, …), newest first, without the Termine (they are in
/// "Alle Termine ansehen"). The first few show, "Alle … Einträge zeigen"
/// opens the rest. Same entries and rights as the Verlauf; removing an
/// entry stays there.
class _PersonHistorySection extends ConsumerStatefulWidget {
  const _PersonHistorySection({required this.personId});

  final int personId;

  /// Entries shown before "Alle … Einträge zeigen".
  static const collapsedCount = 5;

  @override
  ConsumerState<_PersonHistorySection> createState() => _PersonHistorySectionState();
}

class _PersonHistorySectionState extends ConsumerState<_PersonHistorySection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final history = ref.watch(personHistoryProvider(widget.personId)).valueOrNull;
    if (history == null) return const SizedBox.shrink();
    final entries = rdPersonOwnHistory(history);
    final limit = _PersonHistorySection.collapsedCount;
    final shown = _expanded || entries.length <= limit ? entries : entries.take(limit).toList();
    return Padding(
      key: const Key('rd-person-history'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RdGroupLabel(l10n.personHistory),
          if (entries.isEmpty)
            RdCard(
              padding: const EdgeInsets.all(14),
              child: Text(l10n.redesignHistoryEmpty, style: RdType.meta(p, size: 15)),
            )
          else
            RdGroupedList(
              children: [
                for (final item in shown) rdPersonHistoryEntryRow(context, item),
                if (entries.length > limit)
                  RdListRow(
                    key: const Key('rd-person-history-toggle'),
                    title: _expanded ? l10n.rdPersonHistoryShowLess : l10n.rdPersonHistoryShowAll(entries.length),
                    titleColor: p.link,
                    leading: Icon(_expanded ? Icons.expand_less : Icons.expand_more, color: p.link),
                    showChevron: false,
                    onTap: () => setState(() => _expanded = !_expanded),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// The person's own history entries of `personHistoryProvider` (newest
/// first), without the Termine.
List<Map<String, dynamic>> rdPersonOwnHistory(List<Map<String, dynamic>> history) => [
  for (final item in history)
    if (item['type'] is int && item['type'] != PlayerHistoryType.attendance.value) item,
];
