import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/design_theme.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/components/components.dart';
import '../../data/pitch.dart';
import '../../data/practice_settings.dart';
import '../../data/tuner_instruments.dart';

/// Name of a tuner instrument ("Violine", "Chromatisch").
String tunerInstrumentLabel(AppLocalizations l10n, TunerInstrument instrument, String lang) =>
    instrument.family == TunerFamily.chromatic ? l10n.practiceTunerChromatic : instrument.label(lang);

/// The strings of [tuning] ("G D A E").
String tuningNotes(TunerTuning tuning, String lang) => tuning.strings.map((m) => noteName(m, lang)).join(' ');

/// "Standard" or the name of the tuning, with its notes.
String tuningLabel(AppLocalizations l10n, TunerTuning tuning, String lang) =>
    tuning.label ?? l10n.practiceTunerStandardTuning;

String _instrumentDetail(AppLocalizations l10n, TunerInstrument i, String lang) {
  if (i.family == TunerFamily.chromatic) return l10n.practiceTunerChromaticHint;
  if (i.hasStrings) return tuningNotes(i.tunings.first, lang);
  return l10n.practiceTunerInKey(noteName(i.keyPitchClass, lang));
}

Widget _sheetBody(BuildContext sheet, List<Widget> children) => SafeArea(
  top: false,
  child: SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
  ),
);

Future<T?> _showSheet<T>(BuildContext context, Widget Function(BuildContext) builder) => showModalBottomSheet<T>(
  context: context,
  useRootNavigator: true,
  showDragHandle: true,
  isScrollControlled: true,
  backgroundColor: context.rd.bg,
  builder:
      (sheet) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * 0.85),
        child: builder(sheet),
      ),
);

/// Picks the instrument of the Stimmgerät, grouped like the catalog; the
/// own instrument is marked.
Future<TunerInstrument?> showTunerInstrumentSheet(
  BuildContext context, {
  required TunerInstrument current,
  TunerInstrument? own,
}) {
  final l10n = context.l10n;
  final lang = Localizations.localeOf(context).languageCode;
  final groups = <String, List<TunerInstrument>>{
    l10n.practiceTunerGroupStrings: tunerInstruments.where((i) => i.family == TunerFamily.strings).toList(),
    l10n.practiceTunerGroupPlucked: tunerInstruments.where((i) => i.family == TunerFamily.plucked).toList(),
    l10n.practiceTunerGroupWind: tunerInstruments.where((i) => i.family == TunerFamily.wind).toList(),
    l10n.practiceTunerGroupOther: tunerInstruments.where((i) => i.family == TunerFamily.chromatic).toList(),
  };
  return _showSheet<TunerInstrument>(
    context,
    (sheet) => _sheetBody(sheet, [
      for (final entry in groups.entries) ...[
        RdGroupLabel(entry.key),
        RdGroupedList(
          children: [
            for (final i in entry.value)
              RdListRow(
                title: tunerInstrumentLabel(l10n, i, lang),
                subtitle:
                    i.id == own?.id
                        ? '${l10n.practiceTunerMine} · ${_instrumentDetail(l10n, i, lang)}'
                        : _instrumentDetail(l10n, i, lang),
                selected: i.id == current.id,
                showChevron: false,
                trailing: i.id == current.id ? Icon(Icons.check, color: sheet.rd.primary) : null,
                onTap: () => Navigator.of(sheet).pop(i),
              ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    ]),
  );
}

/// Picks a tuning (guitar).
Future<TunerTuning?> showTunerTuningSheet(
  BuildContext context, {
  required TunerInstrument instrument,
  required TunerTuning current,
}) {
  final l10n = context.l10n;
  final lang = Localizations.localeOf(context).languageCode;
  return _showSheet<TunerTuning>(
    context,
    (sheet) => _sheetBody(sheet, [
      RdGroupLabel(l10n.practiceTunerTuning),
      RdGroupedList(
        children: [
          for (final t in instrument.tunings)
            RdListRow(
              title: tuningLabel(l10n, t, lang),
              subtitle: tuningNotes(t, lang),
              selected: t.id == current.id,
              showChevron: false,
              trailing: t.id == current.id ? Icon(Icons.check, color: sheet.rd.primary) : null,
              onTap: () => Navigator.of(sheet).pop(t),
            ),
        ],
      ),
    ]),
  );
}

/// Kammerton a′ (415–466 Hz), with the usual values as shortcuts.
Future<void> showTunerA4Sheet(BuildContext context) {
  final l10n = context.l10n;
  return _showSheet<void>(
    context,
    (sheet) => Consumer(
      builder: (sheet, ref, _) {
        final p = sheet.rd;
        final settings = ref.watch(practiceSettingsProvider);
        void set(int hz) => ref.read(practiceSettingsProvider.notifier).update(settings.copyWith(a4: hz));
        return _sheetBody(sheet, [
          RdGroupLabel(l10n.practiceTunerA4),
          RdCard(
            child: Row(
              children: [
                IconButton.filledTonal(
                  tooltip: '−1 Hz',
                  onPressed: settings.a4 > tunerMinA4 ? () => set(settings.a4 - 1) : null,
                  icon: const Icon(Icons.remove),
                ),
                Expanded(
                  child: Text(
                    l10n.practiceTunerHz(settings.a4),
                    key: const ValueKey('tuner-a4-value'),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: p.text),
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: '+1 Hz',
                  onPressed: settings.a4 < tunerMaxA4 ? () => set(settings.a4 + 1) : null,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final hz in const [440, 441, 442, 443])
                RdChoiceChip(label: l10n.practiceTunerHz(hz), selected: settings.a4 == hz, onTap: () => set(hz)),
            ],
          ),
          const SizedBox(height: 12),
          Text(l10n.practiceTunerA4Hint, style: RdType.meta(p, size: 13)),
        ]);
      },
    ),
  );
}
