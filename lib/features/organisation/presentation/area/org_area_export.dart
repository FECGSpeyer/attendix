part of 'org_area_page.dart';

enum _ExportPeriod { month, year }

enum _ExportFormat { monthGrid, yearGrid, yearList }

/// Tab „Export“: month or year overview of all groups as PDF (share, save,
/// print), with group and Termin-Art filters.
class _OrgAreaExport extends ConsumerStatefulWidget {
  const _OrgAreaExport({required this.org});

  final OrgAreaOrg org;

  @override
  ConsumerState<_OrgAreaExport> createState() => _OrgAreaExportState();
}

class _OrgAreaExportState extends ConsumerState<_OrgAreaExport> {
  _ExportPeriod _period = _ExportPeriod.month;
  _ExportFormat _yearFormat = _ExportFormat.yearGrid;
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  late int _year = DateTime.now().year;
  final Set<int> _hiddenGroups = {};
  final Set<String> _hiddenTypes = {};
  bool _busy = false;

  _ExportFormat get _format => _period == _ExportPeriod.month ? _ExportFormat.monthGrid : _yearFormat;

  OrgAreaRange get _range => _period == _ExportPeriod.month
      ? (orgId: widget.org.id, from: _month, to: DateTime(_month.year, _month.month + 1, 0))
      : (orgId: widget.org.id, from: DateTime(_year), to: DateTime(_year, 12, 31));

  String get _periodLabel => _period == _ExportPeriod.month
      ? DateFormat.yMMMM(currentIntlLocale()).format(_month)
      : '$_year';

  void _shift(int delta) => setState(() {
        if (_period == _ExportPeriod.month) {
          _month = DateTime(_month.year, _month.month + delta);
        } else {
          _year += delta;
        }
      });

  List<OrgAreaEvent> _filtered(List<OrgAreaEvent> events) => events
      .where((e) => !_hiddenGroups.contains(e.tenantId))
      .where((e) => !_hiddenTypes.contains(e.typeName ?? ''))
      .toList();

  Future<Uint8List?> _build() async {
    final l10n = context.l10n;
    final groups = await ref.read(orgAreaGroupsProvider(widget.org.id).future);
    final events = _filtered(await ref.read(orgAreaEventsProvider(_range).future));
    final pdfGroups = {
      for (final g in groups)
        g.id: OrgCalendarPdfGroup(name: g.name, abbreviation: g.abbreviation, colorIndex: g.colorIndex),
    };
    final printed = [
      for (final e in events)
        if (pdfGroups[e.tenantId] case final g?)
          OrgCalendarPdfEvent(
            day: e.day,
            lastDay: e.lastDay,
            time: e.allDay ? '' : e.timeRange.split('–').first,
            title: e.title,
            group: g,
            place: e.place,
          ),
    ];
    final legend = [
      for (final g in groups)
        if (g.shares && !_hiddenGroups.contains(g.id)) pdfGroups[g.id]!,
    ];
    final branding = await PdfBranding.fromSource(
      logoUrl: widget.org.logoUrl,
      text: (widget.org.brandingText ?? '').isNotEmpty ? widget.org.brandingText : widget.org.name,
    );
    final note = _hiddenTypes.isEmpty
        ? l10n.orgAreaPdfSubtitle(widget.org.name)
        : '${l10n.orgAreaPdfSubtitle(widget.org.name)} · ${l10n.orgAreaPdfWithout(_hiddenTypes.join(', '))}';
    final locale = currentIntlLocale();
    switch (_format) {
      case _ExportFormat.monthGrid:
        return OrgCalendarPdf.buildMonths(
          months: [_month],
          events: printed,
          groups: legend,
          titleOf: (m) => DateFormat.yMMMM(locale).format(m),
          subtitle: note,
          branding: branding,
        );
      case _ExportFormat.yearGrid:
        return OrgCalendarPdf.buildYearGrid(
          year: _year,
          events: printed,
          groups: legend,
          title: l10n.orgAreaPdfYearTitle(_year),
          subtitle: note,
          branding: branding,
        );
      case _ExportFormat.yearList:
        return OrgCalendarPdf.buildList(
          months: [for (var m = 1; m <= 12; m++) DateTime(_year, m)],
          events: printed,
          groups: legend,
          title: l10n.orgAreaPdfYearTitle(_year),
          subtitle: note,
          branding: branding,
        );
    }
  }

  String get _fileName {
    final l10n = context.l10n;
    final base = _period == _ExportPeriod.month
        ? l10n.orgAreaPdfFileMonth(widget.org.name, DateFormat('yyyy-MM').format(_month))
        : l10n.orgAreaPdfFileYear(widget.org.name, _year);
    return '${base.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')}.pdf';
  }

  Future<void> _run({required bool print}) async {
    if (_busy) return;
    final l10n = context.l10n;
    setState(() => _busy = true);
    try {
      final bytes = await _build();
      if (bytes == null || !mounted) return;
      if (print) {
        await NativeFileService.printPdf(bytes, _fileName);
      } else {
        await NativeFileService.saveBytes(bytes, _fileName);
      }
    } catch (_) {
      if (mounted) ToastHelper.showError(context, l10n.orgAreaExportFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final groups = _groupsOf(ref, widget.org.id).where((g) => g.shares).toList();
    final eventsAsync = ref.watch(orgAreaEventsProvider(_range));
    final events = eventsAsync.valueOrNull ?? const <OrgAreaEvent>[];
    final typeNames = {
      for (final e in events)
        if ((e.typeName ?? '').isNotEmpty) e.typeName!,
    }.toList()
      ..sort();
    final count = _filtered(events).length;

    Widget formatRow(_ExportFormat f, String title, String subtitle) => RdListRow(
          key: Key('org-area-format-${f.name}'),
          title: title,
          subtitle: subtitle,
          showChevron: false,
          selected: _yearFormat == f,
          trailing: _yearFormat == f ? Icon(Icons.check_circle, color: p.primary) : null,
          onTap: () => setState(() => _yearFormat = f),
        );

    return RdPage(
      children: [
        _OrgAreaHeader(org: widget.org, title: l10n.orgAreaTabExport),
        RdSegmented<_ExportPeriod>(
          key: const Key('org-area-export-period'),
          values: _ExportPeriod.values,
          selected: _period,
          labelOf: (v) => v == _ExportPeriod.month ? l10n.orgAreaExportMonth : l10n.orgAreaExportYear,
          onChanged: (v) => setState(() => _period = v),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            RdCircleButton(icon: Icons.chevron_left, label: l10n.orgAreaPrevPeriod, onPressed: () => _shift(-1)),
            Expanded(child: Text(_periodLabel, textAlign: TextAlign.center, style: RdType.section(p))),
            RdCircleButton(icon: Icons.chevron_right, label: l10n.orgAreaNextPeriod, onPressed: () => _shift(1)),
          ],
        ),
        const SizedBox(height: 18),
        RdGroupLabel(l10n.orgAreaExportFormat),
        if (_period == _ExportPeriod.month)
          RdGroupedList(children: [
            RdListRow(
              title: l10n.orgAreaFormatMonth,
              subtitle: l10n.orgAreaFormatMonthHint,
              showChevron: false,
              trailing: Icon(Icons.check_circle, color: p.primary),
            ),
          ])
        else
          RdGroupedList(children: [
            formatRow(_ExportFormat.yearGrid, l10n.orgAreaFormatYearGrid, l10n.orgAreaFormatYearGridHint),
            formatRow(_ExportFormat.yearList, l10n.orgAreaFormatYearList, l10n.orgAreaFormatYearListHint),
          ]),
        if (groups.length > 1) ...[
          const SizedBox(height: 18),
          RdGroupLabel(l10n.orgAreaTabGroups),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final g in groups)
                RdChoiceChip(
                  label: g.name,
                  selected: !_hiddenGroups.contains(g.id),
                  onTap: () => setState(() => _hiddenGroups.contains(g.id) ? _hiddenGroups.remove(g.id) : _hiddenGroups.add(g.id)),
                ),
            ],
          ),
        ],
        if (typeNames.isNotEmpty) ...[
          const SizedBox(height: 18),
          RdGroupLabel(l10n.orgAreaExportTypes),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in typeNames)
                RdChoiceChip(
                  label: t,
                  selected: !_hiddenTypes.contains(t),
                  onTap: () => setState(() => _hiddenTypes.contains(t) ? _hiddenTypes.remove(t) : _hiddenTypes.add(t)),
                ),
            ],
          ),
        ],
        const SizedBox(height: 18),
        Text(
          eventsAsync.isLoading ? l10n.redesignTodayLoading : l10n.orgAreaExportCount(count),
          style: RdType.meta(p),
        ),
        const SizedBox(height: 12),
        RdPrimaryButton(
          key: const Key('org-area-export-share'),
          label: l10n.orgAreaExportShare,
          icon: Icons.ios_share,
          onPressed: _busy || eventsAsync.isLoading ? null : () => _run(print: false),
        ),
        const SizedBox(height: 10),
        RdOutlineButton(
          key: const Key('org-area-export-print'),
          label: l10n.orgAreaExportPrint,
          icon: Icons.print_outlined,
          onPressed: _busy || eventsAsync.isLoading ? null : () => _run(print: true),
        ),
        const SizedBox(height: 32),
      ],
    );
  }
}
