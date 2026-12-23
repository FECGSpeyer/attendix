import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart' show sha1;
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

import '../../providers/branding_providers.dart';
import '../downloads_folder.dart';
import 'audio_player_state.dart';
import 'media_session.dart';

/// Factory for the underlying `just_audio` `AudioPlayer`.
///
/// Tests override this with a fake; production uses the real player.
final audioPlayerFactoryProvider = Provider<AudioPlayer Function()>(
  (_) => AudioPlayer.new,
);

/// Downloads a recording to a local file and returns its path (null if that
/// fails). Used when the native player reports no length for a streamed
/// file, see [AudioPlayerService].
final audioLocalCopyProvider = Provider<Future<String?> Function(String url, String fileName)>(
  (_) => _downloadAudio,
);

Future<String?> _downloadAudio(String url, String fileName) async {
  try {
    final dir = Directory('${(await getTemporaryDirectory()).path}/audio');
    // Only a real extension from the (server) name: no "/../" in the path.
    final dot = fileExtensionStart(fileName);
    final ext = dot < 0 ? '.mp3' : fileName.substring(dot).toLowerCase();
    // Signed URLs carry a token: the path without the query names the file.
    final key = sha1.convert(Uri.parse(url).replace(query: '').toString().codeUnits).toString();
    final file = File('${dir.path}/$key$ext');
    if (await file.exists() && await file.length() > 0) return file.path;
    final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 60));
    if (response.statusCode != 200 || response.bodyBytes.isEmpty) return null;
    await dir.create(recursive: true);
    await file.writeAsBytes(response.bodyBytes, flush: true);
    return file.path;
  } catch (e) {
    debugPrint('Audio download failed: $e');
    return null;
  }
}

/// INTEGRATION: an entry of a playback queue (Ionic `AudioQueueItem`).
/// The URL is resolved lazily (e.g. signed storage URLs).
class AudioQueueItem {
  const AudioQueueItem({
    required this.fileName,
    required this.title,
    required this.resolveUrl,
  });

  final String fileName;
  final String title;
  final Future<String> Function() resolveUrl;
}

/// Position in the playback queue (Ionic `queue` / `queueIndex` signals).
class AudioQueueInfo {
  const AudioQueueInfo({this.length = 0, this.index = -1});

  final int length;
  final int index;

  /// More than one track queued (shows the skip buttons).
  bool get hasQueue => length > 1;
  bool get hasNext => index < length - 1;
  bool get hasPrevious => index > 0;
}

/// Queue state of [AudioPlayerService] (kept separate from the Freezed
/// [AudioPlayerState] so the player bar can show next/previous buttons).
final audioQueueInfoProvider = StateProvider<AudioQueueInfo>((_) => const AudioQueueInfo());

/// Cross-cutting audio playback service.
///
/// Mirrors Ionic v4.0.5 `AudioPlayerService` (`audio-player.service.ts`).
/// Exactly one file plays at a time. Calling `play`/`playFromUrl` while
/// another file is loaded stops the current playback first.
class AudioPlayerService extends Notifier<AudioPlayerState> {
  AudioPlayer? _player;
  StreamSubscription<bool>? _playingSub;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration?>? _durationSub;
  StreamSubscription<ProcessingState>? _processingSub;

  static const _audioExtensions = [
    '.mp3',
    '.wav',
    '.ogg',
    '.m4a',
    '.aac',
    '.flac',
    '.wma',
    '.webm',
    '.opus',
  ];

  /// True if the file name ends with any recognized audio extension.
  static bool isAudioFile(String fileName) {
    final lower = fileName.toLowerCase();
    return _audioExtensions.any(lower.endsWith);
  }

  /// Seconds after which "previous" restarts the current track instead of
  /// skipping back (Ionic RESTART_THRESHOLD).
  static const restartThreshold = Duration(seconds: 3);

  List<AudioQueueItem> _queue = const [];
  int _queueIndex = -1;

  /// Incremented on every track change to ignore stale URL resolutions.
  int _loadToken = 0;

  void _setQueue(List<AudioQueueItem> items, int index) {
    _queue = items;
    _queueIndex = index;
    try {
      ref.read(audioQueueInfoProvider.notifier).state =
          AudioQueueInfo(length: items.length, index: index);
    } catch (_) {
      // Provider container already disposed.
    }
  }

  /// `m:ss` formatting for slider labels (e.g. `1:30`, `12:45`).
  static String formatTime(Duration d) {
    if (d == Duration.zero) return '0:00';
    final m = d.inMinutes;
    final s = d.inSeconds.remainder(60);
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  /// MEDIA_REALTIME: lock-screen controls (Ionic `MediaSessionBridge`).
  MediaSessionBridge _mediaSession = const NoopMediaSessionBridge();

  @override
  AudioPlayerState build() {
    ref.onDispose(_disposePlayer);
    _mediaSession = ref.read(mediaSessionBridgeProvider);
    _registerMediaSessionHandlers();
    return const AudioPlayerState();
  }

  /// MEDIA_REALTIME: Ionic `registerMediaSessionHandlers`.
  void _registerMediaSessionHandlers() {
    final session = _mediaSession;
    if (!session.isSupported) return;
    session.setActionHandler(MediaSessionAction.play, (_) => unawaited(_player?.play()));
    session.setActionHandler(MediaSessionAction.pause, (_) => unawaited(_player?.pause()));
    session.setActionHandler(MediaSessionAction.stop, (_) => unawaited(_player?.pause()));
    session.setActionHandler(MediaSessionAction.previousTrack, (_) {
      unawaited(previous().catchError((_) => stop()));
    });
    session.setActionHandler(MediaSessionAction.nextTrack, (_) {
      unawaited(next().catchError((_) => stop()));
    });
    session.setActionHandler(MediaSessionAction.seekTo, (seekTime) {
      if (seekTime == null || _player == null) return;
      unawaited(seek(seekTime));
    });
  }

  /// MEDIA_REALTIME: Ionic `syncPositionState`.
  void _syncPositionState() {
    final player = _player;
    if (player == null || state.currentFileName == null) return;
    _mediaSession.setPositionState(state.duration, player.position);
  }

  /// Branding logo as lock-screen cover (Ionic `audioPlayer.coverUrl`).
  /// Waits briefly for the branding to load: read synchronously it is often
  /// still loading on the first track, and the system player then stays
  /// without a picture. Null (no logo, slow or failed) lets the bridge show
  /// the Attendix icon.
  Future<String?> _coverUrl() async {
    try {
      final source = await ref
          .read(brandingSourceProvider.future)
          .timeout(const Duration(seconds: 3));
      final url = source?.logoUrl?.trim();
      return (url == null || url.isEmpty) ? null : url;
    } catch (_) {
      return null;
    }
  }

  /// Plays a single file. Stops any previous playback and clears the queue.
  /// [brandedCover] false (public Werk page): the system player shows the
  /// Attendix icon, not the logo of a group the visitor is signed in to.
  Future<void> playFromUrl(
    String url,
    String fileName,
    String songName, {
    bool brandedCover = true,
  }) async {
    _loadToken++;
    _setQueue(const [], -1);
    await _load(url, fileName, songName, brandedCover: brandedCover);
  }

  /// INTEGRATION: plays a list of audio files starting at [startIndex] and
  /// advances automatically when a track ends (Ionic `playQueue`).
  Future<void> playQueue(List<AudioQueueItem> items, [int startIndex = 0]) async {
    _setQueue(items, -1);
    await _playQueueItem(startIndex);
  }

  Future<void> next() async {
    if (_queueIndex >= _queue.length - 1) return;
    await _playQueueItem(_queueIndex + 1);
  }

  Future<void> previous() async {
    final player = _player;
    if ((player != null && player.position > restartThreshold) || _queueIndex <= 0) {
      await seek(Duration.zero);
      return;
    }
    await _playQueueItem(_queueIndex - 1);
  }

  Future<void> _playQueueItem(int index) async {
    if (index < 0 || index >= _queue.length) return;
    final item = _queue[index];
    final token = ++_loadToken;
    _setQueue(_queue, index);
    await _player?.pause();
    final String url;
    try {
      url = await item.resolveUrl();
    } catch (_) {
      // Ionic playQueueItem: a URL that cannot be resolved resets the player.
      if (token == _loadToken) await _stopInternal();
      rethrow;
    }
    if (token != _loadToken) return;
    await _load(url, item.fileName, item.title);
  }

  Future<void> _load(
    String url,
    String fileName,
    String songName, {
    bool brandedCover = true,
  }) async {
    await _stopInternal(keepQueue: true);

    // Loads in parallel with the recording, see [_coverUrl].
    final coverFuture = brandedCover && _mediaSession.isSupported
        ? _coverUrl()
        : Future<String?>.value();

    final player = ref.read(audioPlayerFactoryProvider)();
    _player = player;
    _wireStreams(player);

    try {
      // Web: the page is cross-origin isolated (COEP require-corp in
      // web/_headers, needed for multi-threaded Skwasm). A plain <audio>
      // request is no-cors and gets blocked because Supabase Storage sends
      // no Cross-Origin-Resource-Policy header. As a CORS request
      // (crossorigin="anonymous") it is allowed: Storage answers with
      // Access-Control-Allow-Origin.
      if (kIsWeb) await player.setWebCrossOrigin(WebCrossOrigin.anonymous);
      var loadedDuration = await player.setUrl(url);
      // The iPhone app on a Mac (AVPlayer) can report no length for a
      // streamed MP3; just_audio then clamps the position to 0:00 and the
      // progress never moves. A local copy always has its length.
      if (!kIsWeb && (loadedDuration == null || loadedDuration <= Duration.zero) && _player == player) {
        final local = await ref.read(audioLocalCopyProvider)(url, fileName);
        if (local != null && _player == player) {
          loadedDuration = await player.setFilePath(local);
        }
      }

      // Race guard: a newer playFromUrl call may have superseded us
      // while setUrl was loading. If so, _player no longer points to
      // our player — dispose ours (the newer call only cleans up the
      // player that was active when IT started, not us) and bail out
      // without touching state or calling play.
      if (_player != player) {
        await player.stop();
        await player.dispose();
        return;
      }

      state = state.copyWith(
        currentUrl: url,
        currentFileName: fileName,
        currentSongName: songName,
        duration: loadedDuration ?? Duration.zero,
        currentTime: Duration.zero,
        isSeeking: false,
      );
      if (_mediaSession.isSupported) {
        final coverUrl = await coverFuture;
        if (_player != player) return;
        _mediaSession.setMetadata(
          songName.isNotEmpty ? songName : fileName,
          'Attendix',
          coverUrl: coverUrl,
        );
        _mediaSession.setTrackSkipping(_queue.length > 1);
      }
      await player.play();
    } catch (_) {
      // setUrl or play failed (network drop, bad URL, codec error).
      // Tear down so we're not left wired to a half-initialized player.
      if (_player == player) {
        await _stopInternal();
      }
      rethrow;
    }
  }

  Future<void> togglePlayPause() async {
    final player = _player;
    if (player == null) return;
    if (state.isPlaying) {
      await player.pause();
    } else {
      await player.play();
    }
  }

  Future<void> stop() {
    _loadToken++;
    return _stopInternal();
  }

  Future<void> seek(Duration position) async {
    final player = _player;
    if (player == null) return;
    await player.seek(position);
    state = state.copyWith(currentTime: position);
    _syncPositionState();
  }

  void startSeeking() {
    state = state.copyWith(isSeeking: true);
  }

  Future<void> stopSeeking(Duration position) async {
    state = state.copyWith(isSeeking: false);
    await seek(position);
  }

  void _wireStreams(AudioPlayer player) {
    _playingSub = player.playingStream.listen((p) {
      state = state.copyWith(isPlaying: p);
      // MEDIA_REALTIME: also reflects pauses from the lock screen/headphones.
      if (state.currentFileName != null) {
        _mediaSession.setPlaybackState(
          p ? MediaSessionPlayback.playing : MediaSessionPlayback.paused,
        );
        _syncPositionState();
      }
    });
    _positionSub = player.positionStream.listen((pos) {
      // Anti-flicker: while the user drags the slider, ignore the player's
      // own position updates so the knob doesn't snap back.
      if (state.isSeeking) return;
      state = state.copyWith(currentTime: pos);
    });
    _durationSub = player.durationStream.listen((d) {
      if (d != null) {
        state = state.copyWith(duration: d);
        _syncPositionState();
      }
    });
    _processingSub = player.processingStateStream.listen((s) {
      if (s == ProcessingState.completed) {
        // INTEGRATION: queue advances automatically (Ionic onEnded).
        if (_queueIndex >= 0 && _queueIndex < _queue.length - 1) {
          unawaited(next().catchError((_) => _stopInternal()));
          return;
        }
        state = state.copyWith(
          isPlaying: false,
          currentTime: Duration.zero,
        );
        // Ionic (HTMLAudio): after 'ended' Play (bar or lock screen) starts
        // the track from the beginning. just_audio keeps `playing` true after
        // completion, so play() would be a no-op – pause and rewind.
        unawaited(_rewindAfterEnd(player));
      }
    });
  }

  Future<void> _rewindAfterEnd(AudioPlayer player) async {
    try {
      await player.pause();
      if (_player != player) return;
      await player.seek(Duration.zero);
      if (_player != player) return;
      // The pause above synced the lock screen at the end position; report
      // the rewind too (like [seek]), otherwise it stays at the end.
      _syncPositionState();
    } catch (e) {
      debugPrint('Audio rewind after end failed: $e');
    }
  }

  Future<void> _stopInternal({bool keepQueue = false}) async {
    if (!keepQueue) _setQueue(const [], -1);
    await _playingSub?.cancel();
    await _positionSub?.cancel();
    await _durationSub?.cancel();
    await _processingSub?.cancel();
    _playingSub = null;
    _positionSub = null;
    _durationSub = null;
    _processingSub = null;

    final player = _player;
    if (player != null) {
      await player.stop();
      await player.dispose();
      _player = null;
    }
    state = const AudioPlayerState();
    if (!keepQueue) {
      // MEDIA_REALTIME: Ionic resetPlayback.
      _mediaSession.setPlaybackState(MediaSessionPlayback.none);
      _mediaSession.clearMetadata();
    }
  }

  void _disposePlayer() {
    // Best-effort fire-and-forget; a Notifier's onDispose can't await.
    unawaited(_stopInternal());
  }
}

final audioPlayerServiceProvider =
    NotifierProvider<AudioPlayerService, AudioPlayerState>(
  AudioPlayerService.new,
);
