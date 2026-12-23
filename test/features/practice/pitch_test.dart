import 'dart:math' as math;
import 'dart:typed_data';

import 'package:attendix/features/practice/data/pitch.dart';
import 'package:flutter_test/flutter_test.dart';

Float64List _tone(double hz, {int sampleRate = 44100, double seconds = 0.5, bool saw = false}) {
  final n = (sampleRate * seconds).round();
  final out = Float64List(n);
  for (var i = 0; i < n; i++) {
    final t = i / sampleRate;
    out[i] = saw ? 0.5 * (2 * ((hz * t) % 1) - 1) : 0.5 * math.sin(2 * math.pi * hz * t);
  }
  return out;
}

double? _track(Float64List samples) {
  final tracker = PitchTracker(inputSampleRate: 44100);
  double? last;
  // Feed in chunks like the microphone does.
  for (var i = 0; i < samples.length; i += 1600) {
    for (final hz in tracker.add(Float64List.sublistView(samples, i, math.min(i + 1600, samples.length)))) {
      if (hz != null) last = hz;
    }
  }
  return last;
}

void main() {
  group('note math', () {
    test('midi and Hz', () {
      expect(midiToHz(69), closeTo(440, 1e-9));
      expect(midiToHz(69, a4: 442), closeTo(442, 1e-9));
      expect(midiToHz(57), closeTo(220, 1e-9));
      expect(hzToMidi(261.6256), closeTo(60, 1e-3));
      expect(centsBetween(445, 440), closeTo(19.56, 0.01));
    });

    test('German and English note names', () {
      expect(
        [for (var m = 60; m < 72; m++) noteName(m, 'de')],
        ['C', 'Cis', 'D', 'Es', 'E', 'F', 'Fis', 'G', 'Gis', 'A', 'B', 'H'],
      );
      expect(noteName(70, 'en'), 'B♭');
      expect(noteName(71, 'en'), 'B');
      expect(noteOctave(69), 4);
    });
  });

  group('pitch detection', () {
    for (final hz in [41.2, 55.0, 98.0, 196.0, 440.0, 659.3, 1046.5]) {
      test('sine $hz Hz within 3 cent', () {
        final found = _track(_tone(hz, seconds: hz < 60 ? 1 : 0.5));
        expect(found, isNotNull);
        expect(centsBetween(found!, hz).abs(), lessThan(3));
      });
    }

    test('sawtooth (rich overtones) is not taken for an octave', () {
      final found = _track(_tone(110, saw: true));
      expect(centsBetween(found!, 110).abs(), lessThan(5));
    });

    test('silence gives no pitch', () {
      expect(_track(Float64List(44100)), isNull);
    });

    test('PCM16 bytes to samples', () {
      final bytes = Uint8List.fromList([0x00, 0x40, 0x00, 0xC0]);
      expect(pcm16ToSamples(bytes), [0.5, -0.5]);
    });

    test('reference tone is detected as its own pitch', () {
      final tone = referenceTone(440);
      final detector = PitchDetector(sampleRate: 22050);
      final hz = detector.detect(Float64List.sublistView(tone, 4000, 6048));
      expect(centsBetween(hz!, 440).abs(), lessThan(3));
    });
  });
}
