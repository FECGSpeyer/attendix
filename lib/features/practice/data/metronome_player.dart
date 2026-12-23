import 'dart:io' show File;

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

import 'metronome_engine.dart';

/// Plays a [MetronomeLoop] endlessly with just_audio. The loop is a whole
/// number of bars, so looping it keeps the beat.
class MetronomePlayer {
  MetronomePlayer(this._createPlayer);

  final AudioPlayer Function() _createPlayer;
  AudioPlayer? _player;
  int _fileCounter = 0;

  bool get isPlaying => _player?.playing ?? false;

  /// Position inside the current loop.
  Duration get position => _player?.position ?? Duration.zero;

  Future<void> play(MetronomeLoop loop) async {
    final player = _player ??= _createPlayer();
    await _configureSession();
    await player.stop();
    await player.setAudioSource(await _source(loop), preload: true);
    await player.setLoopMode(LoopMode.one);
    await player.seek(Duration.zero);
    // Not awaited: play() completes only when playback stops.
    player.play();
  }

  Future<void> stop() async {
    await _player?.stop();
  }

  Future<void> dispose() async {
    final player = _player;
    _player = null;
    await player?.dispose();
  }

  /// Plays like music (also with the iPhone's silent switch on).
  Future<void> _configureSession() async {
    if (kIsWeb) return;
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
    } catch (_) {
      // Default session on platforms without audio_session.
    }
  }

  Future<AudioSource> _source(MetronomeLoop loop) async {
    if (kIsWeb) {
      return AudioSource.uri(Uri.dataFromBytes(loop.wav, mimeType: 'audio/wav'));
    }
    // A new name per loop: players cache files by path.
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/attendix_metronome_${_fileCounter++ % 2}.wav');
    await file.writeAsBytes(loop.wav, flush: true);
    return AudioSource.file(file.path);
  }
}
