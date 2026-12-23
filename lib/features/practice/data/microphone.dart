import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:record/record.dart';

import 'pitch.dart';

/// Why the Stimmgerät cannot listen.
enum MicrophoneProblem { denied, unavailable }

class MicrophoneException implements Exception {
  const MicrophoneException(this.problem);
  final MicrophoneProblem problem;
}

/// Microphone samples for the Stimmgerät. Nothing is recorded or stored:
/// the samples only pass through the pitch detection.
abstract class TunerMicrophone {
  int get sampleRate;

  /// Starts listening; throws [MicrophoneException].
  Future<Stream<Float64List>> start();
  Future<void> stop();
  Future<void> dispose();
}

final tunerMicrophoneFactoryProvider = Provider<TunerMicrophone Function()>((_) => RecordTunerMicrophone.new);

class RecordTunerMicrophone implements TunerMicrophone {
  final AudioRecorder _recorder = AudioRecorder();

  @override
  int get sampleRate => 44100;

  @override
  Future<Stream<Float64List>> start() async {
    bool allowed;
    try {
      allowed = await _recorder.hasPermission();
    } catch (_) {
      throw const MicrophoneException(MicrophoneProblem.unavailable);
    }
    if (!allowed) throw const MicrophoneException(MicrophoneProblem.denied);
    try {
      final stream = await _recorder.startStream(
        RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: sampleRate,
          numChannels: 1,
          // Raw signal: noise suppression and gain control bend the pitch.
          autoGain: false,
          echoCancel: false,
          noiseSuppress: false,
        ),
      );
      return stream.map(pcm16ToSamples);
    } catch (_) {
      throw const MicrophoneException(MicrophoneProblem.unavailable);
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _recorder.stop();
    } catch (_) {
      // Not running.
    }
  }

  @override
  Future<void> dispose() async {
    try {
      await _recorder.dispose();
    } catch (_) {
      // Already gone.
    }
  }
}
