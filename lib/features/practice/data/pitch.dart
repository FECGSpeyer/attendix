import 'dart:math' as math;
import 'dart:typed_data';

/// Note math and pitch detection of the Stimmgerät. Pure Dart, so it runs
/// on every platform (also in the browser) and is easy to test.

const int tunerMinA4 = 415;
const int tunerMaxA4 = 466;
const int tunerDefaultA4 = 440;

/// Frequency of MIDI note [midi] for the Kammerton a′ = [a4] Hz.
double midiToHz(num midi, {num a4 = 440}) => a4 * math.pow(2, (midi - 69) / 12).toDouble();

/// MIDI note (with fraction) of [hz].
double hzToMidi(double hz, {num a4 = 440}) => 69 + 12 * math.log(hz / a4) / math.ln2;

/// Distance from [hz] to [targetHz] in cents (100 per semitone).
double centsBetween(double hz, double targetHz) => 1200 * math.log(hz / targetHz) / math.ln2;

const _germanNames = ['C', 'Cis', 'D', 'Es', 'E', 'F', 'Fis', 'G', 'Gis', 'A', 'B', 'H'];
const _englishNames = ['C', 'C♯', 'D', 'E♭', 'E', 'F', 'F♯', 'G', 'G♯', 'A', 'B♭', 'B'];

/// Note name without octave ("Fis", "B", "H" in German; "F♯", "B♭", "B" in
/// English).
String noteName(int midi, String languageCode) {
  final names = languageCode == 'de' ? _germanNames : _englishNames;
  return names[midi % 12];
}

/// Scientific octave number (A4 = 440 Hz).
int noteOctave(int midi) => midi ~/ 12 - 1;

/// YIN pitch detection (de Cheveigné & Kawahara 2002) on mono samples.
class PitchDetector {
  PitchDetector({
    required this.sampleRate,
    this.minHz = 27,
    this.maxHz = 1600,
    this.threshold = 0.12,
    this.minRms = 0.01,
  });

  final double sampleRate;
  final double minHz;
  final double maxHz;

  /// YIN threshold: lower is stricter.
  final double threshold;

  /// Quieter frames count as silence.
  final double minRms;

  /// Frames should hold at least two periods of [minHz].
  int get minFrameLength => (2 * sampleRate / minHz).ceil();

  /// The fundamental frequency of [frame] in Hz, or null for silence or
  /// noise.
  double? detect(Float64List frame) {
    var sum = 0.0;
    for (final s in frame) {
      sum += s * s;
    }
    if (frame.isEmpty || math.sqrt(sum / frame.length) < minRms) return null;

    final maxTau = math.min(frame.length ~/ 2, (sampleRate / minHz).ceil());
    final minTau = math.max(2, (sampleRate / maxHz).floor());
    final window = frame.length - maxTau;
    if (window <= 0 || maxTau <= minTau) return null;

    final diff = Float64List(maxTau + 1);
    for (var tau = 1; tau <= maxTau; tau++) {
      var d = 0.0;
      for (var i = 0; i < window; i++) {
        final delta = frame[i] - frame[i + tau];
        d += delta * delta;
      }
      diff[tau] = d;
    }

    // Cumulative mean normalized difference.
    final cmnd = Float64List(maxTau + 1)..[0] = 1;
    var running = 0.0;
    for (var tau = 1; tau <= maxTau; tau++) {
      running += diff[tau];
      cmnd[tau] = running == 0 ? 1 : diff[tau] * tau / running;
    }

    var tau = -1;
    for (var t = minTau; t <= maxTau; t++) {
      if (cmnd[t] < threshold) {
        while (t + 1 <= maxTau && cmnd[t + 1] < cmnd[t]) {
          t++;
        }
        tau = t;
        break;
      }
    }
    if (tau < 0) return null;

    // Parabolic interpolation around the minimum.
    var betterTau = tau.toDouble();
    if (tau > 1 && tau < maxTau) {
      final s0 = cmnd[tau - 1], s1 = cmnd[tau], s2 = cmnd[tau + 1];
      final denominator = 2 * (2 * s1 - s2 - s0);
      if (denominator != 0) betterTau = tau + (s2 - s0) / denominator;
    }
    return sampleRate / betterTau;
  }
}

/// Converts little-endian 16-bit PCM bytes to samples in [-1, 1].
Float64List pcm16ToSamples(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  final out = Float64List(bytes.length ~/ 2);
  for (var i = 0; i < out.length; i++) {
    out[i] = data.getInt16(i * 2, Endian.little) / 32768;
  }
  return out;
}

/// Collects microphone samples into overlapping frames, halves the sample
/// rate (enough for tuning, twice as fast) and detects their pitch. The
/// result is smoothed over the last few frames.
class PitchTracker {
  PitchTracker({required int inputSampleRate, this.frameLength = 2048, this.hop = 1024})
    : detector = PitchDetector(sampleRate: inputSampleRate / 2);

  final PitchDetector detector;
  final int frameLength;
  final int hop;
  final List<double> _buffer = [];
  final List<double> _recent = [];
  double? _carry;

  /// Adds input samples; returns the smoothed pitch of every complete
  /// frame (null entries for silence).
  List<double?> add(Float64List input) {
    // Average pairs of samples (simple low-pass + decimation).
    var i = 0;
    if (_carry != null && input.isNotEmpty) {
      _buffer.add((_carry! + input[0]) / 2);
      _carry = null;
      i = 1;
    }
    for (; i + 1 < input.length; i += 2) {
      _buffer.add((input[i] + input[i + 1]) / 2);
    }
    if (i < input.length) _carry = input[i];

    final results = <double?>[];
    while (_buffer.length >= frameLength) {
      final frame = Float64List.fromList(_buffer.sublist(0, frameLength));
      _buffer.removeRange(0, hop);
      results.add(_smooth(detector.detect(frame)));
    }
    return results;
  }

  double? _smooth(double? hz) {
    if (hz == null) {
      _recent.clear();
      return null;
    }
    // A jump of more than a semitone starts over (a new note).
    if (_recent.isNotEmpty && (centsBetween(hz, _recent.last)).abs() > 100) _recent.clear();
    _recent.add(hz);
    if (_recent.length > 5) _recent.removeAt(0);
    final sorted = [..._recent]..sort();
    return sorted[sorted.length ~/ 2];
  }

  void reset() {
    _buffer.clear();
    _recent.clear();
    _carry = null;
  }
}

/// A sine tone (with soft start and end) as one loop of [seconds], for
/// "Ton spielen".
Float64List referenceTone(double hz, {int sampleRate = 22050, double seconds = 2}) {
  final n = (sampleRate * seconds).round();
  final out = Float64List(n);
  final fade = sampleRate * 0.02;
  for (var i = 0; i < n; i++) {
    final env = math.min(1.0, math.min(i / fade, (n - i) / fade));
    // A little second harmonic makes low notes audible on phone speakers.
    final t = i / sampleRate;
    out[i] = (0.75 * math.sin(2 * math.pi * hz * t) + 0.25 * math.sin(4 * math.pi * hz * t)) * env * 0.6;
  }
  return out;
}
