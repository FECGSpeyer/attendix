part of 'org_area_page.dart';

enum _EventsView { list, month }

/// Tab „Termine“: Termine of all groups per month, as a list or a month
/// calendar, filterable by group.
class _OrgAreaEvents extends ConsumerStatefulWidget {
  const _OrgAreaEvents({required this.org, required this.groupFilter, required this.onGroupFilter});

  final OrgAreaOrg org;
  final int? groupFilter;
  final ValueChanged<int?> onGroupFilter;

  @override
  ConsumerState<_OrgAreaEvents> createState() => _OrgAreaEventsState();
}

class _OrgAreaEventsState extends ConsumerState<_OrgAreaEvents> {
  _EventsView _view = _EventsView.list;
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _selectedDay = _today();

  OrgAreaRange get _range => (
        orgId: widget.org.id,
        from: _month,
        to: DateTime(_month.year, _month.month + 1, 0),
      );

  void _shiftMonth(int delta) => setState(() {
        _month = DateTime(_month.year, _month.month + delta);
        final today = _today();
        _selectedDay = today.year == _month.year && today.month == _month.month ? today : _month;
      });

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final groups = _groupsOf(ref, widget.org.id);
    final eventsAsync = ref.watch(orgAreaEventsProvider(_range));
    final filter = widget.groupFilter;
    final monthLabel = DateFormat.yMMMM(currentIntlLocale()).format(_month);

    Future<void> refresh() async {
      ref.invalidate(orgAreaEventsProvider(_range));
      await ref.read(orgAreaEventsProvider(_range).future).catchError((_) => const <OrgAreaEvent>[]);
    }

    void open(OrgAreaEvent e) => openOrgAreaEvent(
          context,
          event: e,
          group: orgAreaGroupOf(groups, e.tenantId),
          orgName: widget.org.name,
          backLabel: l10n.orgAreaTabEvents,
        );

    final children = <Widget>[
      _OrgAreaHeader(org: widget.org, title: l10n.orgAreaTabEvents),
      RdSegmented<_EventsView>(
        key: const Key('org-area-events-view'),
        values: _EventsView.values,
        selected: _view,
        labelOf: (v) => v == _EventsView.list ? l10n.orgAreaViewList : l10n.orgAreaViewMonth,
        onChanged: (v) => setState(() => _view = v),
      ),
      const SizedBox(height: 12),
      if (groups.length > 1) ...[
        RdChipScroller(children: [
          RdChoiceChip(
            label: l10n.orgAreaAllGroups,
            selected: filter == null,
            onTap: () => widget.onGroupFilter(null),
          ),
          for (final g in groups.where((g) => g.shares)) ...[
            const SizedBox(width: 8),
            RdChoiceChip(
              label: g.name,
              selected: filter == g.id,
              onTap: () => widget.onGroupFilter(filter == g.id ? null : g.id),
            ),
          ],
        ]),
        const SizedBox(height: 12),
      ],
      Row(
        children: [
          RdCircleButton(icon: Icons.chevron_left, label: l10n.orgAreaPrevMonth, onPressed: () => _shiftMonth(-1)),
          Expanded(
            child: Text(
              monthLabel,
              textAlign: TextAlign.center,
              style: RdType.section(p),
            ),
          ),
          RdCircleButton(icon: Icons.chevron_right, label: l10n.orgAreaNextMonth, onPressed: () => _shiftMonth(1)),
        ],
      ),
      const SizedBox(height: 12),
    ];

    eventsAsync.when(
      loading: () => children.add(OrgAreaInfo(text: l10n.redesignTodayLoading, loading: true)),
      error: (_, __) => children.add(OrgAreaInfo(text: l10n.redesignTodayLoadFailed, onRetry: refresh)),
      data: (all) {
        final events = filter == null ? all : all.where((e) => e.tenantId == filter).toList();
        if (_view == _EventsView.month) {
          children.add(_OrgMonthGrid(
            month: _month,
            events: events,
            groups: groups,
            selected: _selectedDay,
            onSelect: (d) => setState(() => _selectedDay = d),
          ));
          final day = _selectedDay;
          if (day != null && day.month == _month.month) {
            final ofDay = events.where((e) => e.coversDay(day)).toList();
            children.add(const SizedBox(height: 14));
            children.add(RdCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  RdEyebrow(DateFormat.MMMMEEEEd(currentIntlLocale()).format(day)),
                  const SizedBox(height: 6),
                  if (ofDay.isEmpty)
                    Text(l10n.orgAreaDayNone, style: RdType.meta(p))
                  else
                    for (final e in ofDay)
                      OrgAreaEventTile(event: e, group: orgAreaGroupOf(groups, e.tenantId), onTap: () => open(e)),
                ],
              ),
            ));
          }
          return;
        }
        if (events.isEmpty) {
          children.add(OrgAreaInfo(text: l10n.orgAreaMonthNone));
          return;
        }
        final today = _today();
        children.add(RdCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < events.length; i++) ...[
                if (i > 0) Divider(height: 1, thickness: 1, color: p.line),
                OrgAreaEventTile(
                  event: events[i],
                  group: orgAreaGroupOf(groups, events[i].tenantId),
                  showDate: true,
                  dimmed: events[i].lastDay.isBefore(today),
                  onTap: () => open(events[i]),
                ),
              ],
            ],
          ),
        ));
      },
    );

    return RdPage(onRefresh: refresh, children: children);
  }
}

/// Month calendar: one cell per day with a dot per Termin (colour = group).
class _OrgMonthGrid extends StatelessWidget {
  const _OrgMonthGrid({
    required this.month,
    required this.events,
    required this.groups,
    required this.selected,
    required this.onSelect,
  });

  final DateTime month;
  final List<OrgAreaEvent> events;
  final List<OrgAreaGroup> groups;
  final DateTime? selected;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final locale = currentIntlLocale();
    final first = DateTime(month.year, month.month);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final lead = first.weekday - 1; // Monday first
    final today = _today();
    // Monday..Sunday short names in the app language.
    final monday = DateTime(2024, 1, 1);
    final weekdays = [for (var i = 0; i < 7; i++) DateFormat.E(locale).format(monday.add(Duration(days: i)))];

    final cells = <Widget>[
      for (final w in weekdays)
        Center(child: Text(w, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.text2))),
      for (var i = 0; i < lead; i++) const SizedBox.shrink(),
    ];
    for (var d = 1; d <= daysInMonth; d++) {
      final day = DateTime(month.year, month.month, d);
      final ofDay = events.where((e) => e.coversDay(day)).toList();
      final isSelected = selected != null && selected == day;
      final isToday = day == today;
      final weekend = day.weekday >= 6;
      final dots = [
        for (final e in ofDay.take(4)) orgAreaGroupColor(orgAreaGroupOf(groups, e.tenantId)?.colorIndex ?? 0),
      ];
      cells.add(Semantics(
        button: true,
        selected: isSelected,
        label: '${DateFormat.MMMMEEEEd(locale).format(day)}, ${l10n.orgAreaEventsCount(ofDay.length)}',
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => onSelect(day),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? p.text : null,
                  shape: BoxShape.circle,
                  border: isToday && !isSelected ? Border.all(color: p.text, width: 1.5) : null,
                ),
                child: Text(
                  '$d',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? p.bg : (weekend ? p.text2 : p.text),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 7,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final c in dots) ...[OrgAreaDot(c, size: 6), const SizedBox(width: 2)],
                  ],
                ),
              ),
            ],
          ),
        ),
      ));
    }

    final shown = groups.where((g) => g.shares).toList();
    return RdCard(
      key: const Key('org-area-month-grid'),
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 0.95,
            children: cells,
          ),
          if (shown.length > 1) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  for (final g in shown)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        OrgAreaDot(orgAreaGroupColor(g.colorIndex), size: 8),
                        const SizedBox(width: 6),
                        Text(g.name, style: RdType.meta(p, size: 12)),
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
