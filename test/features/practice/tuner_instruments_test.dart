import 'package:attendix/features/practice/data/pitch.dart';
import 'package:attendix/features/practice/data/tuner_instruments.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('standard tunings', () {
    String notes(String id) => tunerInstrumentById(id).tunings.first.strings.map((m) => noteName(m, 'de')).join(' ');
    expect(notes('violin'), 'G D A E');
    expect(notes('viola'), 'C G D A');
    expect(notes('cello'), 'C G D A');
    expect(notes('guitar'), 'E A D G H E');
    expect(tunerInstrumentById('violin').tunings.first.strings, [55, 62, 69, 76]);
    expect(tunerInstrumentById('cello').tunings.first.strings, [36, 43, 50, 57]);
  });

  test('every string has exactly one peg', () {
    for (final i in tunerInstruments.where((i) => i.hasStrings)) {
      final pegs = [...i.leftPegs, ...i.rightPegs]..sort();
      for (final t in i.tunings) {
        expect(pegs, List.generate(t.strings.length, (n) => n), reason: '${i.id} ${t.id}');
      }
    }
  });

  test('ids are unique and unknown ids fall back to chromatic', () {
    final ids = tunerInstruments.map((i) => i.id).toList();
    expect(ids.toSet().length, ids.length);
    expect(tunerInstrumentById('nope').family, TunerFamily.chromatic);
    expect(tunerInstrumentById(null).id, tunerDefaultInstrumentId);
  });

  test('catalog mapping with related instruments', () {
    expect(tunerInstrumentForCatalog('violin')?.id, 'violin');
    expect(tunerInstrumentForCatalog('piccolo')?.id, 'flute');
    expect(tunerInstrumentForCatalog('euphonium')?.id, 'trombone');
    expect(tunerInstrumentForCatalog('piano'), isNull);
    expect(tunerInstrumentForCatalog(null), isNull);
  });

  test('transposing instruments', () {
    final clarinet = tunerInstrumentById('clarinet');
    final alto = tunerInstrumentById('alto_saxophone');
    expect(clarinet.transposes, isTrue);
    expect(noteName(clarinet.keyPitchClass, 'de'), 'B');
    expect(noteName(alto.keyPitchClass, 'de'), 'Es');
    expect(noteName(tunerInstrumentById('horn').keyPitchClass, 'de'), 'F');
    expect(tunerInstrumentById('flute').transposes, isFalse);
    // Concert B♭ is a written C on a B♭ clarinet.
    expect(noteName(10 + clarinet.transposition, 'de'), 'C');
  });

  test('nearest string and reference octave', () {
    final violin = tunerInstrumentById('violin').tunings.first.strings;
    expect(nearestString(violin, 445), 2);
    expect(nearestString(violin, 300), 1);
    expect(nearestString(const [], 300), isNull);
    expect(referenceMidi(9, 60), 57);
    expect(referenceMidi(10, 41), 46);
  });

  test('readings: strings, chosen string, chromatic and Kammerton', () {
    final violin = tunerInstrumentById('violin');
    final r = tunerReading(instrument: violin, hz: 437, a4: 440);
    expect(r.stringIndex, 2);
    expect(r.cents, lessThan(0));
    expect(r.inTune, isFalse);

    final chosen = tunerReading(instrument: violin, hz: 437, a4: 440, stringIndex: 3);
    expect(chosen.targetMidi, 76);

    expect(tunerReading(instrument: violin, hz: 442, a4: 442).inTune, isTrue);

    final chromatic = tunerReading(instrument: tunerInstrumentById('chromatic'), hz: 262, a4: 440);
    expect(chromatic.targetMidi, 60);
    expect(chromatic.stringIndex, isNull);
    expect(chromatic.inTune, isTrue);

    final dropD = tunerInstrumentById('guitar').tuning('drop_d');
    expect(tunerReading(instrument: tunerInstrumentById('guitar'), tuning: dropD, hz: 73.4, a4: 440).targetMidi, 38);
  });
}
