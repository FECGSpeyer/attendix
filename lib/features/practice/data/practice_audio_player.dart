import 'dart:io' show File;
import 'dart:typed_data';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

/// Plays a WAV loop endlessly with just_audio: the metronome (a whole
/// number of bars, so looping keeps the beat) and the reference tone of
/// the Stimmgerät.
class PracticeAudioPlayer {
  PracticeAudioPlayer(this._createPlayer, {this.fileName = 'practice'});

  final AudioPlayer Function() _createPlayer;

  /// Prefix of the temporary files (one per player).
  final String fileName;
  AudioPlayer? _player;
  int _fileCounter = 0;

  bool get isPlaying => _player?.playing ?? false;

  /// Position inside the current loop.
  Duration get position => _player?.position ?? Duration.zero;

  Future<void> playLoop(Uint8List wav) async {
    final player = _player ??= _createPlayer();
    await _configureSession();
    await player.stop();
    await player.setAudioSource(await _source(wav), preload: true);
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

  Future<AudioSource> _source(Uint8List wav) async {
    if (kIsWeb) {
      return AudioSource.uri(Uri.dataFromBytes(wav, mimeType: 'audio/wav'));
    }
    // A new name per loop: players cache files by path.
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/attendix_${fileName}_${_fileCounter++ % 2}.wav');
    await file.writeAsBytes(wav, flush: true);
    return AudioSource.file(file.path);
  }
}
