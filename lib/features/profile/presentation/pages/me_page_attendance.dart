part of 'me_page.dart';

/// Colour of an attendance rate: green from 75 %, amber from 50 %, else red
/// (same thresholds as the person page and the Mitglieder list).
Color _rateColor(RdPalette p, int percent) => percent >= 75 ? p.present : (percent >= 50 ? p.late : p.absent);

/// "Andere Gruppen anzeigen" below the own rate: the own rate in each other
/// group of the user. Folded by default (only loaded once opened), so a
/// member with one group sees nothing new. [alone]: no own rate above (Leitung
/// here, member elsewhere), so the folded link says what it is about.
class _OtherGroupsAttendance extends ConsumerStatefulWidget {
  const _OtherGroupsAttendance({this.alone = false});

  final bool alone;

  @override
  ConsumerState<_OtherGroupsAttendance> createState() => _OtherGroupsAttendanceState();
}

class _OtherGroupsAttendanceState extends ConsumerState<_OtherGroupsAttendance> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final label = _open
        ? l10n.rdTextMeAttendanceOtherGroupsHide
        : (widget.alone ? l10n.rdTextMeAttendanceOtherGroupsAlone : l10n.rdTextMeAttendanceOtherGroupsShow);
    final toggle = Semantics(
      button: true,
      expanded: _open,
      excludeSemantics: true,
      label: label,
      child: InkWell(
        key: const Key('me-other-groups-toggle'),
        borderRadius: BorderRadius.circular(8),
        onTap: () => setState(() => _open = !_open),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            children: [
              Flexible(
                child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.link)),
              ),
              const SizedBox(width: 2),
              Icon(_open ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, size: 20, color: p.link),
            ],
          ),
        ),
      ),
    );
    if (!_open) {
      return Padding(padding: const EdgeInsets.only(top: 4), child: toggle);
    }
    final rates = ref.watch(rdOwnOtherGroupRatesProvider);
    final body = rates.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
      ),
      error: (_, __) => Text(l10n.rdTextMeAttendanceOtherGroupsFailed, style: RdType.meta(p, size: 13)),
      data: (list) => list.isEmpty
          ? Text(l10n.rdTextMeAttendanceOtherGroupsEmpty, style: RdType.meta(p, size: 13))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < list.length; i++) ...[
                  if (i > 0) const SizedBox(height: 12),
                  _GroupRateRow(rate: list[i]),
                ],
              ],
            ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [toggle, const SizedBox(height: 4), body],
      ),
    );
  }
}

/// One other group: logo initials, name, rate with bar, "9 von 14 Terminen".
class _GroupRateRow extends StatelessWidget {
  const _GroupRateRow({required this.rate});

  final OwnGroupRate rate;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final t = rate.tenant;
    final name = t.longName.isNotEmpty ? t.longName : t.shortName;
    final percent = rate.percent;
    final color = percent == null ? p.text2 : _rateColor(p, percent);
    final detail = percent == null
        ? l10n.rdTextMeAttendanceGroupNone
        : l10n.rdTextMeAttendanceGroupCount(rate.counted, rate.attended);
    return Semantics(
      label: '$name: ${percent == null ? '' : '$percent %, '}$detail',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RdInitials(rdInitialsOf(t.shortName.isNotEmpty ? t.shortName : t.longName), size: 32, square: true),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: p.text),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      percent == null ? '–' : '$percent %',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: color),
                    ),
                  ],
                ),
                if (percent != null) ...[
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: percent.clamp(0, 100) / 100,
                      minHeight: 6,
                      color: color,
                      backgroundColor: p.track,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(detail, style: RdType.meta(p, size: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
