part of 'org_area_page.dart';

/// Tab „Heute“: Termine of all groups today (like the card „Heute in der
/// Organisation“) and the next days.
class _OrgAreaToday extends ConsumerWidget {
  const _OrgAreaToday({required this.org, required this.onOpenEvents});

  final OrgAreaOrg org;
  final VoidCallback onOpenEvents;

  static const _nextDays = 14;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final today = _today();
    final range = (orgId: org.id, from: today, to: today.add(const Duration(days: _nextDays)));
    final eventsAsync = ref.watch(orgAreaEventsProvider(range));
    final groups = _groupsOf(ref, org.id);
    final dateLabel = DateFormat.MMMMEEEEd(currentIntlLocale()).format(DateTime.now());

    Future<void> refresh() async {
      ref.invalidate(orgAreaGroupsProvider(org.id));
      ref.invalidate(orgAreaEventsProvider(range));
      await ref.read(orgAreaEventsProvider(range).future).catchError((_) => const <OrgAreaEvent>[]);
    }

    void open(OrgAreaEvent e) => openOrgAreaEvent(
          context,
          event: e,
          group: orgAreaGroupOf(groups, e.tenantId),
          orgName: org.name,
          backLabel: l10n.orgAreaTabToday,
        );

    final children = <Widget>[
      _OrgAreaHeaderToday(org: org, dateLabel: dateLabel),
    ];

    eventsAsync.when(
      loading: () => children.add(OrgAreaInfo(text: l10n.redesignTodayLoading, loading: true)),
      error: (_, __) => children.add(OrgAreaInfo(text: l10n.redesignTodayLoadFailed, onRetry: refresh)),
      data: (events) {
        final todays = events.where((e) => e.coversDay(today)).toList();
        final later = events.where((e) => e.day.isAfter(today)).toList();
        children.add(RdCard(
          key: const Key('org-area-today-card'),
          border: Border.all(color: p.primary.withValues(alpha: 0.35)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RdEyebrow(l10n.orgAreaTodayEyebrow(todays.length)),
              const SizedBox(height: 8),
              if (todays.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(l10n.orgAreaTodayNone, style: RdType.meta(p)),
                )
              else
                for (var i = 0; i < todays.length; i++) ...[
                  if (i > 0) Divider(height: 12, thickness: 1, color: p.line),
                  OrgAreaEventTile(
                    event: todays[i],
                    group: orgAreaGroupOf(groups, todays[i].tenantId),
                    onTap: () => open(todays[i]),
                  ),
                ],
            ],
          ),
        ));
        children.add(const SizedBox(height: 16));
        children.add(RdCard(
          key: const Key('org-area-next-card'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: RdEyebrow(l10n.orgAreaNextDays)),
                  RdTextLink(label: l10n.orgAreaAllEvents, onTap: onOpenEvents),
                ],
              ),
              const SizedBox(height: 8),
              if (later.isEmpty)
                Text(l10n.orgAreaNextNone, style: RdType.meta(p))
              else
                for (final e in later.take(8))
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => open(e),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Row(
                        children: [
                          SizedBox(width: 76, child: Text(orgAreaShortDay(e.date), style: RdType.meta(p, size: 13))),
                          OrgAreaDot(orgAreaGroupColor(orgAreaGroupOf(groups, e.tenantId)?.colorIndex ?? 0)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              e.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 15, color: p.text),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(e.allDay ? l10n.orgAreaAllDay : e.timeRange.split('–').first,
                              style: RdType.meta(p, size: 13)),
                        ],
                      ),
                    ),
                  ),
            ],
          ),
        ));
      },
    );

    return RdPage(onRefresh: refresh, children: children);
  }
}

class _OrgAreaHeaderToday extends StatelessWidget {
  const _OrgAreaHeaderToday({required this.org, required this.dateLabel});

  final OrgAreaOrg org;
  final String dateLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _OrgAreaHeader(org: org, title: l10n.orgAreaTabToday),
        Transform.translate(
          offset: const Offset(0, -10),
          child: Text(dateLabel, style: RdType.meta(p, size: 15)),
        ),
      ],
    );
  }
}
