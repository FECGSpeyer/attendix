import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'metronome_engine.dart';
import 'pitch.dart';

/// Whether "Üben" (Metronom, Stimmgerät) is shown: automatically for people
/// who play an instrument in one of their groups, or always / never.
enum PracticeToolsMode {
  auto,
  show,
  hide;

  static PracticeToolsMode fromKey(String? key) => values.firstWhere((m) => m.name == key, orElse: () => auto);
}

/// Settings of the practice tools, stored on this device only.
class PracticeSettings {
  const PracticeSettings({
    this.mode = PracticeToolsMode.auto,
    this.bpm = metronomeDefaultBpm,
    this.meter = MetronomeMeter.fourFour,
    this.subdivision = MetronomeSubdivision.quarter,
    this.accent = true,
    this.sound = MetronomeSound.wood,
    this.a4 = tunerDefaultA4,
    this.tunerInstrument,
    this.tunerTuning,
    this.showWritten = true,
  });

  final PracticeToolsMode mode;
  final int bpm;
  final MetronomeMeter meter;
  final MetronomeSubdivision subdivision;
  final bool accent;
  final MetronomeSound sound;

  /// Kammerton a′ in Hz.
  final int a4;

  /// Chosen tuner instrument; null until someone picks one (then the own
  /// instrument is preselected).
  final String? tunerInstrument;

  /// Chosen tuning of a guitar ("drop_d"); null = standard.
  final String? tunerTuning;

  /// Transposing wind instruments: show the written note (else sounding).
  final bool showWritten;

  PracticeSettings copyWith({
    PracticeToolsMode? mode,
    int? bpm,
    MetronomeMeter? meter,
    MetronomeSubdivision? subdivision,
    bool? accent,
    MetronomeSound? sound,
    int? a4,
    String? tunerInstrument,
    String? tunerTuning,
    bool? showWritten,
  }) => PracticeSettings(
    mode: mode ?? this.mode,
    bpm: bpm == null ? this.bpm : clampBpm(bpm),
    meter: meter ?? this.meter,
    subdivision: subdivision ?? this.subdivision,
    accent: accent ?? this.accent,
    sound: sound ?? this.sound,
    a4: a4 == null ? this.a4 : a4.clamp(tunerMinA4, tunerMaxA4),
    tunerInstrument: tunerInstrument ?? this.tunerInstrument,
    // A new instrument starts in its standard tuning.
    tunerTuning:
        tunerTuning ?? (tunerInstrument != null && tunerInstrument != this.tunerInstrument ? null : this.tunerTuning),
    showWritten: showWritten ?? this.showWritten,
  );
}

const practiceModeStorageKey = 'practice.mode';
const practiceBpmStorageKey = 'practice.metronome.bpm';
const practiceMeterStorageKey = 'practice.metronome.meter';
const practiceSubdivisionStorageKey = 'practice.metronome.subdivision';
const practiceAccentStorageKey = 'practice.metronome.accent';
const practiceSoundStorageKey = 'practice.metronome.sound';
const practiceA4StorageKey = 'practice.tuner.a4';
const practiceTunerInstrumentStorageKey = 'practice.tuner.instrument';
const practiceTunerTuningStorageKey = 'practice.tuner.tuning';
const practiceShowWrittenStorageKey = 'practice.tuner.written';

final practiceSettingsProvider = NotifierProvider<PracticeSettingsNotifier, PracticeSettings>(
  PracticeSettingsNotifier.new,
);

class PracticeSettingsNotifier extends Notifier<PracticeSettings> {
  /// A change made before the stored settings arrived wins over them.
  bool _changed = false;

  @override
  PracticeSettings build() {
    _load();
    return const PracticeSettings();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_changed) return;
      state = PracticeSettings(
        mode: PracticeToolsMode.fromKey(prefs.getString(practiceModeStorageKey)),
        bpm: clampBpm(prefs.getInt(practiceBpmStorageKey) ?? metronomeDefaultBpm),
        meter: MetronomeMeter.fromKey(prefs.getString(practiceMeterStorageKey)),
        subdivision: MetronomeSubdivision.fromKey(prefs.getString(practiceSubdivisionStorageKey)),
        accent: prefs.getBool(practiceAccentStorageKey) ?? true,
        sound: MetronomeSound.fromKey(prefs.getString(practiceSoundStorageKey)),
        a4: (prefs.getInt(practiceA4StorageKey) ?? tunerDefaultA4).clamp(tunerMinA4, tunerMaxA4),
        tunerInstrument: prefs.getString(practiceTunerInstrumentStorageKey),
        tunerTuning: prefs.getString(practiceTunerTuningStorageKey),
        showWritten: prefs.getBool(practiceShowWrittenStorageKey) ?? true,
      );
    } catch (_) {
      // Keep the defaults when the storage is not available.
    }
  }

  Future<void> update(PracticeSettings next) async {
    _changed = true;
    state = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(practiceModeStorageKey, next.mode.name);
      await prefs.setInt(practiceBpmStorageKey, next.bpm);
      await prefs.setString(practiceMeterStorageKey, next.meter.label);
      await prefs.setString(practiceSubdivisionStorageKey, next.subdivision.name);
      await prefs.setBool(practiceAccentStorageKey, next.accent);
      await prefs.setString(practiceSoundStorageKey, next.sound.name);
      await prefs.setInt(practiceA4StorageKey, next.a4);
      final instrument = next.tunerInstrument;
      if (instrument != null) await prefs.setString(practiceTunerInstrumentStorageKey, instrument);
      final tuning = next.tunerTuning;
      if (tuning == null) {
        await prefs.remove(practiceTunerTuningStorageKey);
      } else {
        await prefs.setString(practiceTunerTuningStorageKey, tuning);
      }
      await prefs.setBool(practiceShowWrittenStorageKey, next.showWritten);
    } catch (_) {
      // The setting still applies for this session.
    }
  }
}
