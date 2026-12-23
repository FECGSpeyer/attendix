import '../../instruments/data/instrument_catalog.dart';
import 'pitch.dart';

/// Instruments of the Stimmgerät with their strings or transposition.

enum TunerFamily { strings, plucked, wind, chromatic }

/// How the illustration is drawn.
enum TunerShape {
  /// Bowed strings: pegbox with scroll, pegs on both sides.
  scroll,

  /// Guitars, basses, ukulele, mandolin and folk instruments: flat head
  /// with tuners on both sides.
  headstock,
  flute,
  reed,
  saxophone,
  trumpet,
  horn,
  trombone,
  tuba,
  chromatic,
}

/// One tuning of a string instrument: the strings from low to high and on
/// which side of the head each peg sits (listed from the nut upwards).
class TunerTuning {
  const TunerTuning({required this.id, required this.strings, this.label});

  final String id;

  /// Name of a guitar tuning ("Drop D"); null for the standard tuning.
  final String? label;

  /// MIDI notes, lowest string first.
  final List<int> strings;
}

class TunerInstrument {
  const TunerInstrument({
    required this.id,
    required this.family,
    required this.shape,
    this.catalogId,
    this.tunings = const [],
    this.leftPegs = const [],
    this.rightPegs = const [],
    this.transposition = 0,
    this.centerMidi = 60,
  });

  final String id;
  final TunerFamily family;
  final TunerShape shape;

  /// Entry of the instrument catalog for the name (and to preselect the
  /// own instrument).
  final String? catalogId;
  final List<TunerTuning> tunings;

  /// String indices whose pegs sit on the left / right, from the nut up.
  final List<int> leftPegs;
  final List<int> rightPegs;

  /// Semitones between written and sounding pitch: written = sounding +
  /// [transposition] (Klarinette in B: 2).
  final int transposition;

  /// Middle of the range, to play reference tones in a fitting octave.
  final int centerMidi;

  bool get hasStrings => tunings.isNotEmpty;

  bool get transposes => transposition % 12 != 0;

  /// Pitch class of the instrument's key (B♭ = 10, E♭ = 3, F = 5); a
  /// written C sounds this note.
  int get keyPitchClass => (12 - transposition % 12) % 12;

  TunerTuning tuning(String? id) => tunings.firstWhere((t) => t.id == id, orElse: () => tunings.first);

  /// Display name from the instrument catalog.
  String label(String languageCode) {
    final entry = catalogId == null ? null : instrumentCatalog.where((i) => i.id == catalogId).firstOrNull;
    return entry?.label(languageCode) ?? id;
  }
}

const _bowedLeft = [0, 1];
const _bowedRight = [3, 2];

const tunerInstruments = <TunerInstrument>[
  // Bowed strings.
  TunerInstrument(
    id: 'violin',
    catalogId: 'violin',
    family: TunerFamily.strings,
    shape: TunerShape.scroll,
    tunings: [
      TunerTuning(id: 'standard', strings: [55, 62, 69, 76]),
    ],
    leftPegs: _bowedLeft,
    rightPegs: _bowedRight,
  ),
  TunerInstrument(
    id: 'viola',
    catalogId: 'viola',
    family: TunerFamily.strings,
    shape: TunerShape.scroll,
    tunings: [
      TunerTuning(id: 'standard', strings: [48, 55, 62, 69]),
    ],
    leftPegs: _bowedLeft,
    rightPegs: _bowedRight,
  ),
  TunerInstrument(
    id: 'cello',
    catalogId: 'cello',
    family: TunerFamily.strings,
    shape: TunerShape.scroll,
    tunings: [
      TunerTuning(id: 'standard', strings: [36, 43, 50, 57]),
    ],
    leftPegs: _bowedLeft,
    rightPegs: _bowedRight,
  ),
  TunerInstrument(
    id: 'double_bass',
    catalogId: 'double_bass',
    family: TunerFamily.strings,
    shape: TunerShape.scroll,
    tunings: [
      TunerTuning(id: 'standard', strings: [28, 33, 38, 43]),
    ],
    leftPegs: _bowedLeft,
    rightPegs: _bowedRight,
  ),
  // Plucked strings.
  TunerInstrument(
    id: 'guitar',
    catalogId: 'guitar',
    family: TunerFamily.plucked,
    shape: TunerShape.headstock,
    tunings: [
      TunerTuning(id: 'standard', strings: [40, 45, 50, 55, 59, 64]),
      TunerTuning(id: 'drop_d', label: 'Drop D', strings: [38, 45, 50, 55, 59, 64]),
      TunerTuning(id: 'dadgad', label: 'DADGAD', strings: [38, 45, 50, 55, 57, 62]),
      TunerTuning(id: 'open_g', label: 'Open G', strings: [38, 43, 50, 55, 59, 62]),
      TunerTuning(id: 'half_down', label: 'E♭', strings: [39, 44, 49, 54, 58, 63]),
    ],
    leftPegs: [0, 1, 2],
    rightPegs: [5, 4, 3],
  ),
  TunerInstrument(
    id: 'bass_guitar',
    catalogId: 'bass_guitar',
    family: TunerFamily.plucked,
    shape: TunerShape.headstock,
    tunings: [
      TunerTuning(id: 'standard', strings: [28, 33, 38, 43]),
    ],
    leftPegs: [0, 1],
    rightPegs: [3, 2],
  ),
  TunerInstrument(
    id: 'ukulele',
    catalogId: 'ukulele',
    family: TunerFamily.plucked,
    shape: TunerShape.headstock,
    // Re-entrant: the G string is higher than the C string.
    tunings: [
      TunerTuning(id: 'standard', strings: [67, 60, 64, 69]),
    ],
    leftPegs: [1, 0],
    rightPegs: [2, 3],
  ),
  TunerInstrument(
    id: 'mandolin',
    catalogId: 'mandolin',
    family: TunerFamily.plucked,
    shape: TunerShape.headstock,
    tunings: [
      TunerTuning(id: 'standard', strings: [55, 62, 69, 76]),
    ],
    leftPegs: [0, 1],
    rightPegs: [3, 2],
  ),
  TunerInstrument(
    id: 'balalaika',
    catalogId: 'balalaika',
    family: TunerFamily.plucked,
    shape: TunerShape.headstock,
    tunings: [
      TunerTuning(id: 'standard', strings: [64, 64, 69]),
    ],
    leftPegs: [0, 1],
    rightPegs: [2],
  ),
  TunerInstrument(
    id: 'domra',
    catalogId: 'domra',
    family: TunerFamily.plucked,
    shape: TunerShape.headstock,
    tunings: [
      TunerTuning(id: 'standard', strings: [64, 69, 74]),
    ],
    leftPegs: [0, 1],
    rightPegs: [2],
  ),
  // Wind instruments.
  TunerInstrument(id: 'flute', catalogId: 'flute', family: TunerFamily.wind, shape: TunerShape.flute, centerMidi: 74),
  TunerInstrument(id: 'oboe', catalogId: 'oboe', family: TunerFamily.wind, shape: TunerShape.reed, centerMidi: 69),
  TunerInstrument(
    id: 'clarinet',
    catalogId: 'bb_clarinet',
    family: TunerFamily.wind,
    shape: TunerShape.reed,
    transposition: 2,
    centerMidi: 66,
  ),
  TunerInstrument(
    id: 'bassoon',
    catalogId: 'bassoon',
    family: TunerFamily.wind,
    shape: TunerShape.reed,
    centerMidi: 50,
  ),
  TunerInstrument(
    id: 'alto_saxophone',
    catalogId: 'alto_saxophone',
    family: TunerFamily.wind,
    shape: TunerShape.saxophone,
    transposition: 9,
    centerMidi: 61,
  ),
  TunerInstrument(
    id: 'tenor_saxophone',
    catalogId: 'tenor_saxophone',
    family: TunerFamily.wind,
    shape: TunerShape.saxophone,
    transposition: 14,
    centerMidi: 54,
  ),
  TunerInstrument(
    id: 'trumpet',
    catalogId: 'trumpet',
    family: TunerFamily.wind,
    shape: TunerShape.trumpet,
    transposition: 2,
    centerMidi: 66,
  ),
  TunerInstrument(
    id: 'horn',
    catalogId: 'horn',
    family: TunerFamily.wind,
    shape: TunerShape.horn,
    transposition: 7,
    centerMidi: 57,
  ),
  TunerInstrument(
    id: 'trombone',
    catalogId: 'trombone',
    family: TunerFamily.wind,
    shape: TunerShape.trombone,
    centerMidi: 50,
  ),
  TunerInstrument(id: 'tuba', catalogId: 'tuba', family: TunerFamily.wind, shape: TunerShape.tuba, centerMidi: 41),
  // Everything else: voice, piano, …
  TunerInstrument(id: 'chromatic', family: TunerFamily.chromatic, shape: TunerShape.chromatic),
];

const tunerDefaultInstrumentId = 'chromatic';

TunerInstrument tunerInstrumentById(String? id) =>
    tunerInstruments.firstWhere((i) => i.id == id, orElse: () => tunerInstruments.last);

/// The tuner instrument for an instrument of the catalog (the own group),
/// with a related one where there is no exact match.
TunerInstrument? tunerInstrumentForCatalog(String? catalogId) {
  if (catalogId == null) return null;
  final exact = tunerInstruments.where((i) => i.catalogId == catalogId).firstOrNull;
  if (exact != null) return exact;
  const related = {
    'clarinet': 'clarinet',
    'a_clarinet': 'clarinet',
    'eb_clarinet': 'clarinet',
    'electric_guitar': 'guitar',
    'soprano_saxophone': 'tenor_saxophone',
    'baritone_saxophone': 'alto_saxophone',
    'cornet': 'trumpet',
    'flugelhorn': 'trumpet',
    'piccolo_trumpet': 'trumpet',
    'bass_trombone': 'trombone',
    'euphonium': 'trombone',
    'baritone_horn': 'trombone',
    'piccolo': 'flute',
    'alto_flute': 'flute',
    'english_horn': 'oboe',
    'contrabassoon': 'bassoon',
    'alto_domra': 'domra',
    'tenor_domra': 'domra',
    'bass_domra': 'domra',
    'alto_balalaika': 'balalaika',
    'bass_balalaika': 'balalaika',
    'contrabass_balalaika': 'balalaika',
  };
  final id = related[catalogId];
  return id == null ? null : tunerInstrumentById(id);
}

/// The string of [strings] closest to [hz] (by cents), or null.
int? nearestString(List<int> strings, double hz, {num a4 = 440}) {
  if (strings.isEmpty) return null;
  var best = 0;
  var bestCents = double.infinity;
  for (var i = 0; i < strings.length; i++) {
    final cents = centsBetween(hz, midiToHz(strings[i], a4: a4)).abs();
    if (cents < bestCents) {
      bestCents = cents;
      best = i;
    }
  }
  return best;
}

/// Sounding note of the reference tone [concertPitchClass] (9 = A, 10 = B)
/// in the octave closest to [centerMidi].
int referenceMidi(int concertPitchClass, int centerMidi) {
  var best = concertPitchClass;
  for (var midi = concertPitchClass; midi < 120; midi += 12) {
    if ((midi - centerMidi).abs() < (best - centerMidi).abs()) best = midi;
  }
  return best;
}

/// What the Stimmgerät shows for a detected frequency.
class TunerReading {
  const TunerReading({required this.hz, required this.targetMidi, required this.cents, this.stringIndex});

  final double hz;

  /// Sounding note the tone is compared with (a string, or the nearest
  /// semitone).
  final int targetMidi;

  /// Deviation from [targetMidi]; negative = too low.
  final double cents;

  /// The string compared with, for string instruments.
  final int? stringIndex;

  /// Within ±5 cent: tuned.
  bool get inTune => cents.abs() <= tunerInTuneCents;
}

const double tunerInTuneCents = 5;

/// Compares [hz] with the chosen string ([stringIndex]), with the nearest
/// string ([stringIndex] null on a string instrument) or with the nearest
/// semitone (wind and chromatic).
TunerReading tunerReading({
  required TunerInstrument instrument,
  required double hz,
  required num a4,
  TunerTuning? tuning,
  int? stringIndex,
}) {
  final strings = tuning?.strings ?? (instrument.hasStrings ? instrument.tunings.first.strings : const <int>[]);
  if (strings.isNotEmpty) {
    final index = stringIndex ?? nearestString(strings, hz, a4: a4)!;
    final target = strings[index.clamp(0, strings.length - 1)];
    return TunerReading(
      hz: hz,
      targetMidi: target,
      cents: centsBetween(hz, midiToHz(target, a4: a4)),
      stringIndex: index,
    );
  }
  final target = hzToMidi(hz, a4: a4).round();
  return TunerReading(hz: hz, targetMidi: target, cents: centsBetween(hz, midiToHz(target, a4: a4)));
}
