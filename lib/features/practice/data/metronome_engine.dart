import 'dart:math' as math;
import 'dart:typed_data';

/// Pure logic of the metronome: tempo range, tempo markings, tap tempo and
/// the audio of one loop. The page plays the loop with just_audio, which
/// keeps the beats sample-exact (a Dart timer drifts audibly).

const int metronomeMinBpm = 30;
const int metronomeMaxBpm = 240;
const int metronomeDefaultBpm = 92;

int clampBpm(num bpm) => bpm.round().clamp(metronomeMinBpm, metronomeMaxBpm);

/// Time signatures. [beats] counts the notes of the denominator per bar
/// (6/8: six eighths). [common] are offered on the own metronome; a Werk
/// may use any of them.
enum MetronomeMeter {
  twoTwo('2/2', 2),
  twoFour('2/4', 2),
  threeFour('3/4', 3),
  fourFour('4/4', 4),
  fiveFour('5/4', 5),
  sixFour('6/4', 6),
  threeEight('3/8', 3),
  sixEight('6/8', 6),
  sevenEight('7/8', 7),
  nineEight('9/8', 9),
  twelveEight('12/8', 12);

  const MetronomeMeter(this.label, this.beats);
  final String label;
  final int beats;

  /// The time signatures of the own metronome (Ich › Metronom).
  static const common = [twoFour, threeFour, fourFour, fiveFour, sixEight];

  static MetronomeMeter fromKey(String? key) => tryParse(key) ?? fourFour;

  /// The time signature with this label (`6/8`), else null.
  static MetronomeMeter? tryParse(String? key) => values.where((m) => m.label == key).firstOrNull;

  /// Compound time: the tempo may count dotted quarters or eighths.
  bool get isCompound => this == sixEight || this == nineEight || this == twelveEight;

  /// The notes the tempo of this time signature may count (first =
  /// suggestion); empty when there is no choice.
  List<MetronomeBeat> get beatOptions => switch (this) {
    twoTwo => const [MetronomeBeat.half, MetronomeBeat.quarter],
    sixEight || nineEight || twelveEight => const [MetronomeBeat.dottedQuarter, MetronomeBeat.eighth],
    _ => const [],
  };

  /// The note counted when none is chosen: alla breve counts halves, the
  /// other ones their denominator (6/8 counts eighths, as before).
  MetronomeBeat get defaultBeat => switch (this) {
    twoTwo => MetronomeBeat.half,
    threeEight || sixEight || sevenEight || nineEight || twelveEight => MetronomeBeat.eighth,
    _ => MetronomeBeat.quarter,
  };
}

/// The note one tempo beat stands for (`songs.tempo_beat`).
enum MetronomeBeat {
  half('half', 2),
  quarter('quarter', 1),
  dottedQuarter('dotted_quarter', 1.5),
  eighth('eighth', 0.5);

  const MetronomeBeat(this.key, this.quarters);

  /// Value stored in the database.
  final String key;

  /// Length in quarter notes.
  final double quarters;

  static MetronomeBeat? tryParse(String? key) => values.where((b) => b.key == key).firstOrNull;
}

/// What sounds in one bar: [beats] clicks (the counted notes) and the
/// beats with a secondary accent (6/8 counted in eighths: the fourth).
class MetronomePulse {
  const MetronomePulse(this.beats, this.secondary);

  final int beats;
  final Set<int> secondary;
}

/// The pulse of [meter] when the tempo counts [beat] (null = its default).
/// A beat the time signature does not offer falls back to the default.
MetronomePulse metronomePulse(MetronomeMeter meter, [MetronomeBeat? beat]) {
  final counted = beat != null && meter.beatOptions.contains(beat) ? beat : meter.defaultBeat;
  if (meter == MetronomeMeter.twoTwo) {
    return counted == MetronomeBeat.quarter ? const MetronomePulse(4, {2}) : const MetronomePulse(2, {});
  }
  if (meter.isCompound) {
    if (counted == MetronomeBeat.dottedQuarter) return MetronomePulse(meter.beats ~/ 3, const {});
    return MetronomePulse(meter.beats, {for (var i = 3; i < meter.beats; i += 3) i});
  }
  if (meter == MetronomeMeter.sixFour) return const MetronomePulse(6, {3});
  return MetronomePulse(meter.beats, const {});
}

/// Clicks per beat: Viertel, Achtel, Triole, Sechzehntel.
enum MetronomeSubdivision {
  quarter(1),
  eighth(2),
  triplet(3),
  sixteenth(4);

  const MetronomeSubdivision(this.clicks);
  final int clicks;

  static MetronomeSubdivision fromKey(String? key) =>
      values.firstWhere((s) => s.name == key, orElse: () => quarter);
}

enum MetronomeSound {
  click,
  wood,
  beep;

  static MetronomeSound fromKey(String? key) =>
      values.firstWhere((s) => s.name == key, orElse: () => wood);
}

/// Italian tempo marking (the same word in every language). [beat] is the
/// counted note: the marking goes by the speed of the quarter notes.
String tempoMarking(int bpm, [MetronomeBeat? beat]) {
  if (beat != null) bpm = (bpm * beat.quarters).round();
  if (bpm < 60) return 'Largo';
  if (bpm < 76) return 'Adagio';
  if (bpm < 108) return 'Andante';
  if (bpm < 120) return 'Moderato';
  if (bpm < 156) return 'Allegro';
  if (bpm < 176) return 'Vivace';
  return 'Presto';
}

/// Tap tempo: the average distance of the taps of the last [window].
class TapTempo {
  TapTempo({this.window = const Duration(milliseconds: 2500)});

  final Duration window;
  final List<DateTime> _taps = [];

  /// Registers a tap at [now]; returns the tempo once there are two taps
  /// within [window], else null.
  int? tap(DateTime now) {
    _taps.removeWhere((t) => now.difference(t) > window);
    _taps.add(now);
    if (_taps.length < 2) return null;
    final span = _taps.last.difference(_taps.first).inMicroseconds;
    final perBeat = span / (_taps.length - 1);
    if (perBeat <= 0) return null;
    return clampBpm(60000000 / perBeat);
  }

  void reset() => _taps.clear();
}

/// Loudness of each click in a bar: 1.0 on the one (when [accent]), 0.75 on
/// the secondary accents of [pulse], 0.6 on other beats, 0.35 on
/// subdivisions.
List<double> clickLevels(
  MetronomePulse pulse,
  MetronomeSubdivision subdivision, {
  required bool accent,
}) {
  final levels = <double>[];
  for (var beat = 0; beat < pulse.beats; beat++) {
    for (var sub = 0; sub < subdivision.clicks; sub++) {
      if (sub > 0) {
        levels.add(0.35);
      } else if (beat == 0 && accent) {
        levels.add(1.0);
      } else if (accent && pulse.secondary.contains(beat)) {
        levels.add(0.75);
      } else {
        levels.add(0.6);
      }
    }
  }
  return levels;
}

/// One loop of the metronome as a 16-bit mono WAV file.
class MetronomeLoop {
  const MetronomeLoop({
    required this.wav,
    required this.bars,
    required this.beatsPerBar,
    required this.beatDuration,
  });

  final Uint8List wav;

  /// Number of whole bars in the loop.
  final int bars;
  final int beatsPerBar;
  final Duration beatDuration;

  Duration get duration => beatDuration * (bars * beatsPerBar);

  /// Beat of the bar (0-based) that sounds at [position] of the loop.
  int beatAt(Duration position) {
    if (beatDuration <= Duration.zero) return 0;
    return (position.inMicroseconds ~/ beatDuration.inMicroseconds) % beatsPerBar;
  }
}

/// Builds whole bars until the loop lasts at least [minLength], so a
/// player that loops with a tiny gap (web) does so rarely.
MetronomeLoop buildMetronomeLoop({
  required int bpm,
  required MetronomeMeter meter,
  MetronomeBeat? beat,
  MetronomeSubdivision subdivision = MetronomeSubdivision.quarter,
  bool accent = true,
  MetronomeSound sound = MetronomeSound.wood,
  int sampleRate = 22050,
  Duration minLength = const Duration(seconds: 20),
}) {
  final tempo = clampBpm(bpm);
  final samplesPerBeat = (sampleRate * 60 / tempo).round();
  final samplesPerClick = samplesPerBeat / subdivision.clicks;
  final pulse = metronomePulse(meter, beat);
  final samplesPerBar = samplesPerBeat * pulse.beats;
  final minSamples = sampleRate * minLength.inMilliseconds ~/ 1000;
  final bars = math.max(1, (minSamples / samplesPerBar).ceil());
  final total = samplesPerBar * bars;
  final samples = Float64List(total);
  final levels = clickLevels(pulse, subdivision, accent: accent);

  for (var bar = 0; bar < bars; bar++) {
    for (var i = 0; i < levels.length; i++) {
      final beat = i ~/ subdivision.clicks;
      final sub = i % subdivision.clicks;
      final start = bar * samplesPerBar + beat * samplesPerBeat + (sub * samplesPerClick).round();
      final level = levels[i];
      _addClick(samples, start, sampleRate, sound, level, strong: level >= 1.0);
    }
  }

  return MetronomeLoop(
    wav: encodeWav16(samples, sampleRate),
    bars: bars,
    beatsPerBar: pulse.beats,
    beatDuration: Duration(microseconds: (samplesPerBeat * 1000000 / sampleRate).round()),
  );
}

void _addClick(
  Float64List out,
  int start,
  int sampleRate,
  MetronomeSound sound,
  double level, {
  required bool strong,
}) {
  final length = (sampleRate * 0.05).round(); // 50 ms
  final freq = switch (sound) {
    MetronomeSound.click => strong ? 1800.0 : 1200.0,
    MetronomeSound.wood => strong ? 1100.0 : 800.0,
    MetronomeSound.beep => strong ? 1320.0 : 880.0,
  };
  final decay = switch (sound) {
    MetronomeSound.click => 0.004,
    MetronomeSound.wood => 0.010,
    MetronomeSound.beep => 0.030,
  };
  for (var n = 0; n < length && start + n < out.length; n++) {
    final t = n / sampleRate;
    final env = math.exp(-t / decay);
    double v;
    switch (sound) {
      case MetronomeSound.click:
        v = math.sin(2 * math.pi * freq * t);
      case MetronomeSound.wood:
        v = 0.7 * math.sin(2 * math.pi * freq * t) + 0.3 * math.sin(2 * math.pi * freq * 2.7 * t);
      case MetronomeSound.beep:
        // Soft attack, so the beep does not crackle.
        v = math.sin(2 * math.pi * freq * t) * math.min(1.0, n / (sampleRate * 0.002));
    }
    out[start + n] += v * env * level * 0.9;
  }
}

/// Encodes samples in [-1, 1] as a 16-bit PCM mono WAV file.
Uint8List encodeWav16(List<double> samples, int sampleRate) {
  final dataBytes = samples.length * 2;
  final bytes = ByteData(44 + dataBytes);
  void ascii(int offset, String s) {
    for (var i = 0; i < s.length; i++) {
      bytes.setUint8(offset + i, s.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  bytes.setUint32(4, 36 + dataBytes, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  bytes.setUint32(16, 16, Endian.little);
  bytes.setUint16(20, 1, Endian.little); // PCM
  bytes.setUint16(22, 1, Endian.little); // mono
  bytes.setUint32(24, sampleRate, Endian.little);
  bytes.setUint32(28, sampleRate * 2, Endian.little);
  bytes.setUint16(32, 2, Endian.little);
  bytes.setUint16(34, 16, Endian.little);
  ascii(36, 'data');
  bytes.setUint32(40, dataBytes, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    final v = (samples[i].clamp(-1.0, 1.0) * 32767).round();
    bytes.setInt16(44 + i * 2, v, Endian.little);
  }
  return bytes.buffer.asUint8List();
}
