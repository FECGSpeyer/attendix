import 'dart:typed_data';

import 'package:attendix/features/practice/data/metronome_engine.dart';
import 'package:flutter_test/flutter_test.dart';

int _u32(Uint8List b, int o) => ByteData.sublistView(b).getUint32(o, Endian.little);

void main() {
  group('Metronom: Tempo', () {
    test('clampBpm keeps 30–240', () {
      expect(clampBpm(10), metronomeMinBpm);
      expect(clampBpm(300), metronomeMaxBpm);
      expect(clampBpm(92.4), 92);
    });

    test('tempo markings', () {
      expect(tempoMarking(40), 'Largo');
      expect(tempoMarking(70), 'Adagio');
      expect(tempoMarking(92), 'Andante');
      expect(tempoMarking(112), 'Moderato');
      expect(tempoMarking(140), 'Allegro');
      expect(tempoMarking(170), 'Vivace');
      expect(tempoMarking(200), 'Presto');
    });

    test('tap tempo averages the taps of the window', () {
      final tap = TapTempo();
      final t0 = DateTime(2026, 12, 23, 12);
      expect(tap.tap(t0), isNull);
      expect(tap.tap(t0.add(const Duration(milliseconds: 500))), 120);
      expect(tap.tap(t0.add(const Duration(milliseconds: 1000))), 120);
      // A pause longer than the window starts over.
      expect(tap.tap(t0.add(const Duration(seconds: 10))), isNull);
    });
  });

  group('Metronom: Takt', () {
    test('accent on the one, secondary accent in 6/8, quiet subdivisions', () {
      MetronomePulse pulse(MetronomeMeter m) => metronomePulse(m);
      expect(clickLevels(pulse(MetronomeMeter.threeFour), MetronomeSubdivision.quarter, accent: true), [1.0, 0.6, 0.6]);
      expect(
        clickLevels(pulse(MetronomeMeter.twoFour), MetronomeSubdivision.eighth, accent: true),
        [1.0, 0.35, 0.6, 0.35],
      );
      expect(clickLevels(pulse(MetronomeMeter.sixEight), MetronomeSubdivision.quarter, accent: true)[3], 0.75);
      expect(
        clickLevels(pulse(MetronomeMeter.fourFour), MetronomeSubdivision.quarter, accent: false),
        [0.6, 0.6, 0.6, 0.6],
      );
    });

    test('Werk time signatures: the counted note sets the clicks per bar', () {
      // 6/8 counts eighths unless the Werk counts dotted quarters.
      expect(metronomePulse(MetronomeMeter.sixEight).beats, 6);
      expect(metronomePulse(MetronomeMeter.sixEight, MetronomeBeat.dottedQuarter).beats, 2);
      expect(metronomePulse(MetronomeMeter.nineEight, MetronomeBeat.dottedQuarter).beats, 3);
      expect(metronomePulse(MetronomeMeter.twelveEight, MetronomeBeat.dottedQuarter).beats, 4);
      expect(metronomePulse(MetronomeMeter.twelveEight).secondary, {3, 6, 9});
      // Alla breve counts halves, or quarters on request.
      expect(metronomePulse(MetronomeMeter.twoTwo).beats, 2);
      expect(metronomePulse(MetronomeMeter.twoTwo, MetronomeBeat.quarter).beats, 4);
      expect(metronomePulse(MetronomeMeter.sevenEight).beats, 7);
      expect(metronomePulse(MetronomeMeter.sixFour).secondary, {3});
      // A note the time signature does not offer falls back to its default.
      expect(metronomePulse(MetronomeMeter.fourFour, MetronomeBeat.dottedQuarter).beats, 4);
      expect(MetronomeMeter.fourFour.beatOptions, isEmpty);
      expect(MetronomeMeter.sixEight.beatOptions.first, MetronomeBeat.dottedQuarter);
    });

    test('tempo marking goes by the speed of the quarters', () {
      expect(tempoMarking(92), 'Andante');
      // ♩. = 60 is as fast as ♩ = 90.
      expect(tempoMarking(60, MetronomeBeat.dottedQuarter), 'Andante');
      expect(tempoMarking(60), 'Adagio');
      expect(tempoMarking(184, MetronomeBeat.eighth), 'Andante');
    });

    test('a 6/8 loop in dotted quarters has two beats per bar', () {
      final loop = buildMetronomeLoop(
        bpm: 60,
        meter: MetronomeMeter.sixEight,
        beat: MetronomeBeat.dottedQuarter,
        sampleRate: 1000,
        minLength: const Duration(seconds: 2),
      );
      expect(loop.beatsPerBar, 2);
      expect(loop.beatDuration, const Duration(seconds: 1));
    });

    test('settings survive a round trip of their keys', () {
      for (final m in MetronomeMeter.values) {
        expect(MetronomeMeter.fromKey(m.label), m);
      }
      for (final s in MetronomeSubdivision.values) {
        expect(MetronomeSubdivision.fromKey(s.name), s);
      }
      expect(MetronomeMeter.fromKey('7/9'), MetronomeMeter.fourFour);
      expect(MetronomeMeter.tryParse('7/9'), isNull);
      for (final b in MetronomeBeat.values) {
        expect(MetronomeBeat.tryParse(b.key), b);
      }
      expect(MetronomeSound.fromKey(null), MetronomeSound.wood);
    });
  });

  group('Metronom: Loop', () {
    test('is a valid WAV of whole bars, at least the minimum length', () {
      final loop = buildMetronomeLoop(bpm: 120, meter: MetronomeMeter.threeFour, sampleRate: 8000);
      final wav = loop.wav;
      expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
      expect(_u32(wav, 24), 8000);
      final samples = _u32(wav, 40) ~/ 2;
      // 120 BPM = 4000 samples per beat, 12000 per bar.
      expect(samples % 12000, 0);
      expect(samples, greaterThanOrEqualTo(8000 * 20));
      expect(loop.bars, samples ~/ 12000);
      expect(loop.beatDuration, const Duration(milliseconds: 500));
      expect(loop.duration, loop.beatDuration * (loop.bars * 3));
    });

    test('clicks start exactly on the beats', () {
      final loop = buildMetronomeLoop(
        bpm: 60,
        meter: MetronomeMeter.twoFour,
        sampleRate: 1000,
        minLength: const Duration(seconds: 2),
      );
      final data = ByteData.sublistView(loop.wav, 44);
      int sample(int i) => data.getInt16(i * 2, Endian.little);
      // Silence right before a beat, sound right after it.
      expect(sample(999), 0);
      expect(sample(1001), isNot(0));
      expect(sample(1500), 0);
    });

    test('beatAt follows the loop position', () {
      final loop = buildMetronomeLoop(bpm: 120, meter: MetronomeMeter.fourFour, sampleRate: 8000);
      expect(loop.beatAt(Duration.zero), 0);
      expect(loop.beatAt(const Duration(milliseconds: 1600)), 3);
      expect(loop.beatAt(const Duration(milliseconds: 2100)), 0);
    });
  });
}
