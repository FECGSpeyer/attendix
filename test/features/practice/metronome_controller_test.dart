import 'dart:async';

import 'package:attendix/data/models/song/song.dart';
import 'package:attendix/features/practice/data/metronome_controller.dart';
import 'package:attendix/features/practice/data/metronome_engine.dart';
import 'package:attendix/features/practice/data/practice_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<MetronomeLoop?> played;

  setUp(() {
    SharedPreferences.setMockInitialValues({practiceBpmStorageKey: 100});
    played = [];
    MetronomeController.debugAudioOverride = (loop) async => played.add(loop);
  });
  tearDown(() => MetronomeController.debugAudioOverride = null);

  const tempo = MetronomeSongTempo(
    songId: 7,
    songName: 'Tochter Zion',
    bpm: 60,
    meter: MetronomeMeter.sixEight,
    beat: MetronomeBeat.dottedQuarter,
  );

  group('Werktempo', () {
    test('a Werk without tempo has none; an unknown time signature is 4/4', () {
      expect(MetronomeSongTempo.of(const Song(id: 1, name: 'A')), isNull);
      final t = MetronomeSongTempo.of(const Song(id: 1, name: 'A', tempoBpm: 400, timeSignature: '7/9'));
      expect(t!.bpm, metronomeMaxBpm);
      expect(t.meter, MetronomeMeter.fourFour);
      expect(t.beat, isNull);
    });

    test('Song reads and writes the new columns', () {
      final song = Song.fromJson({
        'id': 3,
        'name': 'B',
        'tempo_bpm': 92,
        'time_signature': '6/8',
        'tempo_beat': 'dotted_quarter',
      });
      expect(song.tempoBpm, 92);
      expect(song.timeSignature, '6/8');
      expect(song.tempoBeat, 'dotted_quarter');
      final json = song.toJson();
      expect(json['tempo_bpm'], 92);
      expect(json['time_signature'], '6/8');
      expect(json['tempo_beat'], 'dotted_quarter');
      expect(song.copyWith(tempoBpm: 80).tempoBpm, 80);
      expect(song == song.copyWith(), isTrue);
      expect(song == song.copyWith(timeSignature: '3/4'), isFalse);
    });
  });

  group('Metronom-Controller', () {
    test('plays a Werk tempo without touching the own setting', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await container.read(practiceSettingsProvider.notifier).update(const PracticeSettings(bpm: 100));
      final c = container.read(metronomeControllerProvider.notifier);

      c.openSong(tempo);
      expect(await c.start(), isTrue);
      var s = container.read(metronomeControllerProvider);
      expect(s.running, isTrue);
      expect(s.started, isTrue);
      expect(s.pulse.beats, 2);
      expect(played.single!.beatsPerBar, 2);

      c.setBpm(45);
      s = container.read(metronomeControllerProvider);
      expect(s.bpm, 45);
      expect(s.changedFromSong, isTrue);
      expect(container.read(practiceSettingsProvider).bpm, 100);

      c.resetToSong();
      expect(container.read(metronomeControllerProvider).changedFromSong, isFalse);
    });

    test('the same Werk again keeps playing; another one stops it', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final c = container.read(metronomeControllerProvider.notifier);
      c.openSong(tempo);
      await c.start();
      c.setBpm(50);
      c.openSong(tempo);
      expect(container.read(metronomeControllerProvider).bpm, 50);
      expect(container.read(metronomeControllerProvider).running, isTrue);

      c.openSong(const MetronomeSongTempo(songId: 8, songName: 'C', bpm: 120, meter: MetronomeMeter.fourFour));
      final s = container.read(metronomeControllerProvider);
      expect(s.running, isFalse);
      expect(s.bpm, 120);
      expect(played.last, isNull);
    });

    test('closing the Werk stops its metronome and goes back to the own setting', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await container.read(practiceSettingsProvider.notifier).update(const PracticeSettings(bpm: 100));
      final c = container.read(metronomeControllerProvider.notifier);
      c.openSong(tempo);
      await c.start();
      c.closeSong(99); // another Werk: nothing happens
      expect(container.read(metronomeControllerProvider).running, isTrue);
      c.closeSong(7);
      final s = container.read(metronomeControllerProvider);
      expect(s.running, isFalse);
      expect(s.song, isNull);
      expect(s.bpm, 100);
    });

    test('the own metronome stores tempo and time signature', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final c = container.read(metronomeControllerProvider.notifier);
      c.openOwn();
      c.setBpm(130);
      c.setMeter(MetronomeMeter.threeFour);
      await Future<void>.delayed(Duration.zero);
      final settings = container.read(practiceSettingsProvider);
      expect(settings.bpm, 130);
      expect(settings.meter, MetronomeMeter.threeFour);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt(practiceBpmStorageKey), 130);
    });

    test('a stop while the loop loads silences it again', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final loading = Completer<void>();
      final events = <String>[];
      MetronomeController.debugAudioOverride = (loop) async {
        if (loop == null) {
          events.add('stop');
        } else {
          events.add('load');
          await loading.future;
          events.add('play');
        }
      };
      final c = container.read(metronomeControllerProvider.notifier)..openSong(tempo);
      final started = c.start();
      c.closeSong(7);
      loading.complete();
      await started;
      expect(events, ['load', 'stop', 'play', 'stop']);
      expect(container.read(metronomeControllerProvider).running, isFalse);
    });

    test('an edited Werk tempo is followed while nothing was changed', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final c = container.read(metronomeControllerProvider.notifier);
      c.openSong(tempo);
      const edited = MetronomeSongTempo(songId: 7, songName: 'Tochter Zion', bpm: 66, meter: MetronomeMeter.sixEight);
      c.openSong(edited);
      final s = container.read(metronomeControllerProvider);
      expect(s.bpm, 66);
      expect(s.beat, isNull);
      expect(s.song, edited);
    });
  });
}
