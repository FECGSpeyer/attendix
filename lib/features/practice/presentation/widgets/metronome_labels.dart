import '../../../../l10n/l10n.dart';
import '../../data/metronome_engine.dart';

/// Name of a counted note ("Punktierte Viertel").
String metronomeBeatName(AppLocalizations l10n, MetronomeBeat beat) => switch (beat) {
  MetronomeBeat.half => l10n.practiceBeatHalf,
  MetronomeBeat.quarter => l10n.practiceBeatQuarter,
  MetronomeBeat.dottedQuarter => l10n.practiceBeatDottedQuarter,
  MetronomeBeat.eighth => l10n.practiceBeatEighth,
};

/// "92 BPM · 4/4", "60 BPM (Punktierte Viertel) · 6/8" or without time
/// signature "92 BPM". The note is named only where the time signature
/// offers a choice.
String metronomeTempoLabel(AppLocalizations l10n, int bpm, MetronomeMeter? meter, MetronomeBeat? beat) {
  final named = meter != null && beat != null && meter.beatOptions.contains(beat) ? metronomeBeatName(l10n, beat) : null;
  if (meter == null) return named == null ? l10n.practiceTempoOnly(bpm) : l10n.practiceTempoOnlyBeat(bpm, named);
  return named == null
      ? l10n.practiceTempoLabel(bpm, meter.label)
      : l10n.practiceTempoLabelBeat(bpm, named, meter.label);
}
