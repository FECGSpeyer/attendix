import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/audio_player/audio_player_service.dart' show audioPlayerFactoryProvider;
import '../../../data/models/song/song.dart';
import 'metronome_engine.dart';
import 'practice_audio_player.dart';
import 'practice_settings.dart';

/// The tempo of a Werk the metronome was opened with.
class MetronomeSongTempo {
  const MetronomeSongTempo({
    required this.songId,
    required this.songName,
    required this.bpm,
    required this.meter,
    this.beat,
  });

  final int songId;
  final String songName;
  final int bpm;
  final MetronomeMeter meter;

  /// Counted note (only for 2/2, 6/8, 9/8, 12/8); null = default.
  final MetronomeBeat? beat;

  /// The Werk's tempo, or null when it has none (or an unknown one).
  static MetronomeSongTempo? of(Song song) {
    final bpm = song.tempoBpm;
    final id = song.id;
    if (bpm == null || id == null) return null;
    return MetronomeSongTempo(
      songId: id,
      songName: song.name,
      bpm: clampBpm(bpm),
      meter: MetronomeMeter.tryParse(song.timeSignature) ?? MetronomeMeter.fourFour,
      beat: MetronomeBeat.tryParse(song.tempoBeat),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is MetronomeSongTempo &&
      other.songId == songId &&
      other.songName == songName &&
      other.bpm == bpm &&
      other.meter == meter &&
      other.beat == beat;

  @override
  int get hashCode => Object.hash(songId, songName, bpm, meter, beat);
}

/// What the metronome plays now. With [song] set it plays a Werk's tempo:
/// changes then last for this session only and the own setting
/// (Ich › Metronom) stays as it was.
class MetronomeState {
  const MetronomeState({
    required this.bpm,
    required this.meter,
    this.beat,
    this.running = false,
    this.song,
    this.started = false,
  });

  final int bpm;
  final MetronomeMeter meter;
  final MetronomeBeat? beat;
  final bool running;
  final MetronomeSongTempo? song;

  /// Started at least once for [song] (the bar in the Noten shows then).
  final bool started;

  MetronomePulse get pulse => metronomePulse(meter, beat);

  /// Tempo or time signature differ from the Werk's.
  bool get changedFromSong => song != null && (bpm != song!.bpm || meter != song!.meter || beat != song!.beat);

  MetronomeState copyWith({
    int? bpm,
    MetronomeMeter? meter,
    MetronomeBeat? Function()? beat,
    bool? running,
    MetronomeSongTempo? Function()? song,
    bool? started,
  }) => MetronomeState(
    bpm: bpm ?? this.bpm,
    meter: meter ?? this.meter,
    beat: beat == null ? this.beat : beat(),
    running: running ?? this.running,
    song: song == null ? this.song : song(),
    started: started ?? this.started,
  );
}

/// One metronome for the whole app: the Werk row, the big metronome and
/// the bar in the Noten control the same sound, so it keeps playing while
/// the Noten of the Werk are open.
final metronomeControllerProvider = NotifierProvider<MetronomeController, MetronomeState>(MetronomeController.new);

class MetronomeController extends Notifier<MetronomeState> {
  PracticeAudioPlayer? _player;
  MetronomeLoop? _loop;
  Timer? _restartDebounce;

  /// Counts starts and stops: a start whose loading took longer than a
  /// stop that came meanwhile silences itself again.
  int _generation = 0;

  /// Tests: replaces the audio (start/stop) so no player is needed.
  static Future<void> Function(MetronomeLoop? loop)? debugAudioOverride;

  PracticeSettings get _settings => ref.read(practiceSettingsProvider);

  @override
  MetronomeState build() {
    ref.onDispose(() {
      _restartDebounce?.cancel();
      unawaited(_player?.dispose());
    });
    // The own metronome follows the stored setting (it loads after start).
    ref.listen(practiceSettingsProvider, (_, next) {
      if (state.song != null || (state.bpm == next.bpm && state.meter == next.meter)) return;
      state = state.copyWith(bpm: next.bpm, meter: next.meter, beat: () => null);
      _restartSoon();
    });
    final s = ref.read(practiceSettingsProvider);
    return MetronomeState(bpm: s.bpm, meter: s.meter);
  }

  /// Beat of the bar that sounds now, -1 when stopped.
  int get currentBeat {
    final loop = _loop;
    if (loop == null || !state.running) return -1;
    return loop.beatAt(_player?.position ?? Duration.zero);
  }

  /// Opens the metronome for [tempo]. The same Werk again keeps what
  /// plays (and any change made to it); another Werk stops the sound.
  /// With [follow] ("Probehören" in Werk bearbeiten) the edited tempo
  /// replaces any change made to the playing one.
  void openSong(MetronomeSongTempo tempo, {bool follow = false}) {
    final current = state.song;
    if (current?.songId == tempo.songId) {
      if (current != tempo && (follow || !state.changedFromSong)) {
        // The Werk's tempo was edited meanwhile: follow it.
        state = state.copyWith(bpm: tempo.bpm, meter: tempo.meter, beat: () => tempo.beat, song: () => tempo);
        _restartSoon();
      } else {
        state = state.copyWith(song: () => tempo);
      }
      return;
    }
    if (state.running) unawaited(_stopAudio());
    state = MetronomeState(bpm: tempo.bpm, meter: tempo.meter, beat: tempo.beat, song: tempo);
  }

  /// Opens the own metronome (Ich › Metronom) with the stored setting.
  void openOwn() {
    if (state.song == null) {
      final s = _settings;
      state = state.copyWith(bpm: s.bpm, meter: s.meter, beat: () => null);
      return;
    }
    if (state.running) unawaited(_stopAudio());
    final s = _settings;
    state = MetronomeState(bpm: s.bpm, meter: s.meter);
  }

  /// The Werk page of [songId] closed: its metronome stops.
  void closeSong(int songId) {
    if (state.song?.songId != songId) return;
    if (state.running) unawaited(_stopAudio());
    final s = _settings;
    state = MetronomeState(bpm: s.bpm, meter: s.meter);
  }

  /// The metronome page of [songId] (null = the own one) closed. The own
  /// metronome stops; a Werk's keeps playing until its Werk page closes.
  void closePage(int? songId) {
    if (songId != null && state.song?.songId == songId) return;
    if (state.song == null && state.running) stop();
  }

  Future<bool> start() async {
    _restartDebounce?.cancel();
    final s = _settings;
    final loop = buildMetronomeLoop(
      bpm: state.bpm,
      meter: state.meter,
      beat: state.beat,
      subdivision: s.subdivision,
      accent: s.accent,
      sound: s.sound,
    );
    _loop = loop;
    state = state.copyWith(running: true, started: true);
    final generation = ++_generation;
    try {
      final override = debugAudioOverride;
      if (override != null) {
        await override(loop);
      } else {
        final player = _player ??= PracticeAudioPlayer(ref.read(audioPlayerFactoryProvider), fileName: 'metronome');
        await player.playLoop(loop.wav);
      }
      // Stopped (or started anew) while the loop was loading.
      if (generation != _generation) {
        if (!state.running) await _silence();
        return true;
      }
      return true;
    } catch (_) {
      state = state.copyWith(running: false);
      return false;
    }
  }

  void stop() {
    _restartDebounce?.cancel();
    state = state.copyWith(running: false);
    unawaited(_stopAudio());
  }

  Future<bool> toggle() async {
    if (state.running) {
      stop();
      return true;
    }
    return start();
  }

  void setBpm(num bpm) => _change(state.copyWith(bpm: clampBpm(bpm)));

  /// A time signature of the own metronome drops a Werk's counted note.
  void setMeter(MetronomeMeter meter, {MetronomeBeat? beat}) =>
      _change(state.copyWith(meter: meter, beat: () => meter.beatOptions.contains(beat) ? beat : null));

  /// Sets the Werk's tempo, time signature and counted note again.
  void resetToSong() {
    final song = state.song;
    if (song == null) return;
    _change(state.copyWith(bpm: song.bpm, meter: song.meter, beat: () => song.beat));
  }

  /// Subdivision, accent or sound changed in the settings: a running
  /// metronome continues with them.
  void settingsChanged() => _restartSoon();

  void _change(MetronomeState next) {
    state = next;
    if (next.song == null) {
      unawaited(
        ref.read(practiceSettingsProvider.notifier).update(_settings.copyWith(bpm: next.bpm, meter: next.meter)),
      );
    }
    _restartSoon();
  }

  /// A running metronome restarts with the new loop, briefly debounced so a
  /// row of +/- taps does not restart the audio each time.
  void _restartSoon() {
    if (!state.running) return;
    _restartDebounce?.cancel();
    _restartDebounce = Timer(const Duration(milliseconds: 250), () {
      if (state.running) unawaited(start());
    });
  }

  Future<void> _stopAudio() async {
    _restartDebounce?.cancel();
    _generation++;
    _loop = null;
    await _silence();
  }

  Future<void> _silence() async {
    try {
      final override = debugAudioOverride;
      if (override != null) {
        await override(null);
      } else {
        await _player?.stop();
      }
    } catch (_) {
      // Nothing to stop.
    }
  }
}
