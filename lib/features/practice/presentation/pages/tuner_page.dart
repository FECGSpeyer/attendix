import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/services/audio_player/audio_player_service.dart' show audioPlayerFactoryProvider;
import '../../../../core/theme/design_theme.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/components/components.dart';
import '../../data/metronome_engine.dart' show encodeWav16;
import '../../data/microphone.dart';
import '../../data/pitch.dart';
import '../../data/practice_audio_player.dart';
import '../../data/practice_settings.dart';
import '../../data/tuner_instruments.dart';
import '../../data/tuner_providers.dart';
import '../widgets/instrument_illustrations.dart';
import '../widgets/tuner_sheets.dart';

/// Ich › Üben › Stimmgerät: listens to the microphone and shows how far the
/// tone is from the string (string instruments) or the nearest note (wind,
/// chromatic). Nothing is recorded; the samples only pass the detection.
class TunerPage extends ConsumerStatefulWidget {
  const TunerPage({super.key});

  @override
  ConsumerState<TunerPage> createState() => _TunerPageState();
}

class _TunerPageState extends ConsumerState<TunerPage> with WidgetsBindingObserver {
  late final TunerMicrophone _mic;
  late final PracticeAudioPlayer _tone;
  StreamSubscription<Float64List>? _subscription;
  PitchTracker? _tracker;
  MicrophoneProblem? _problem;
  bool _listening = false;
  bool _starting = false;

  TunerReading? _reading;
  Timer? _silence;

  /// Chosen string; null = detect the string.
  int? _string;
  final Set<int> _tuned = {};
  int _inTuneFrames = 0;

  /// Wind: 0 = Orchester-A, 1 = Blasorchester-B.
  int _reference = 0;
  bool _tonePlaying = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _mic = ref.read(tunerMicrophoneFactoryProvider)();
    _tone = PracticeAudioPlayer(ref.read(audioPlayerFactoryProvider), fileName: 'tuner');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_listen());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _silence?.cancel();
    unawaited(_subscription?.cancel());
    unawaited(_mic.dispose());
    unawaited(_tone.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The microphone only runs while the page is visible.
    if (state == AppLifecycleState.resumed) {
      if (!_listening && !_tonePlaying && _problem == null) unawaited(_listen());
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      unawaited(_stopListening());
    }
  }

  Future<void> _listen() async {
    if (_starting || _listening) return;
    _starting = true;
    try {
      final stream = await _mic.start();
      if (!mounted) {
        await _mic.stop();
        return;
      }
      _tracker = PitchTracker(inputSampleRate: _mic.sampleRate);
      _subscription = stream.listen(_onSamples, onError: (_) => _fail(MicrophoneProblem.unavailable));
      setState(() {
        _listening = true;
        _problem = null;
      });
    } on MicrophoneException catch (e) {
      _fail(e.problem);
    } finally {
      _starting = false;
    }
  }

  void _fail(MicrophoneProblem problem) {
    if (!mounted) return;
    setState(() {
      _problem = problem;
      _listening = false;
    });
  }

  Future<void> _stopListening() async {
    await _subscription?.cancel();
    _subscription = null;
    await _mic.stop();
    _tracker?.reset();
    if (mounted) setState(() => _listening = false);
  }

  void _onSamples(Float64List samples) {
    final tracker = _tracker;
    if (tracker == null || !mounted) return;
    for (final hz in tracker.add(samples)) {
      if (hz == null) continue;
      _show(hz);
    }
  }

  void _show(double hz) {
    final settings = ref.read(practiceSettingsProvider);
    final instrument = ref.read(tunerInstrumentProvider);
    final tuning = instrument.hasStrings ? instrument.tuning(settings.tunerTuning) : null;
    final reading = tunerReading(instrument: instrument, tuning: tuning, hz: hz, a4: settings.a4, stringIndex: _string);
    final index = reading.stringIndex;
    if (index != null && reading.inTune) {
      _inTuneFrames++;
    } else {
      _inTuneFrames = 0;
    }
    setState(() {
      _reading = reading;
      if (index != null && _inTuneFrames >= 15) _tuned.add(index);
    });
    _silence?.cancel();
    _silence = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _reading = null);
    });
  }

  void _resetFor() {
    _string = null;
    _tuned.clear();
    _reading = null;
    _inTuneFrames = 0;
  }

  Future<void> _toggleTone(int midi) async {
    final l10n = context.l10n;
    if (_tonePlaying) {
      await _tone.stop();
      setState(() => _tonePlaying = false);
      unawaited(_listen());
      return;
    }
    // The microphone would hear the tone; it listens again afterwards.
    await _stopListening();
    final a4 = ref.read(practiceSettingsProvider).a4;
    try {
      setState(() => _tonePlaying = true);
      await _tone.playLoop(encodeWav16(referenceTone(midiToHz(midi, a4: a4)), 22050));
    } catch (_) {
      if (!mounted) return;
      setState(() => _tonePlaying = false);
      ToastHelper.showError(context, l10n.practiceStartError);
      unawaited(_listen());
    }
  }

  void _update(PracticeSettings next) => ref.read(practiceSettingsProvider.notifier).update(next);

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final settings = ref.watch(practiceSettingsProvider);
    final instrument = ref.watch(tunerInstrumentProvider);
    final own = ref.watch(ownTunerInstrumentProvider);
    final tuning = instrument.hasStrings ? instrument.tuning(settings.tunerTuning) : null;
    final reading = _reading;

    // Reference tone and the note shown without a reading.
    final int toneMidi;
    if (tuning != null) {
      toneMidi = tuning.strings[(_string ?? reading?.stringIndex ?? 0).clamp(0, tuning.strings.length - 1)];
    } else if (instrument.family == TunerFamily.wind) {
      toneMidi = referenceMidi(_reference == 0 ? 9 : 10, instrument.centerMidi);
    } else {
      toneMidi = reading?.targetMidi ?? 69;
    }

    return RdPage(
      children: [
        RdBackLink(
          label: l10n.redesignTabMe,
          onTap: () => context.canPop() ? context.pop() : context.go(RedesignRoutes.me),
        ),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: Semantics(header: true, child: Text(l10n.practiceTuner, style: RdType.largeTitle(p)))),
            TextButton(
              key: const ValueKey('tuner-a4'),
              onPressed: () => showTunerA4Sheet(context),
              child: Text(l10n.practiceTunerHz(settings.a4)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        RdGroupedList(
          children: [
            RdListRow(
              key: const ValueKey('tuner-instrument'),
              leading: const RdRowIcon(Icons.music_note_outlined),
              title: l10n.practiceTunerInstrument,
              value: tunerInstrumentLabel(l10n, instrument, lang),
              onTap: () async {
                final picked = await showTunerInstrumentSheet(context, current: instrument, own: own);
                if (picked != null && picked.id != instrument.id) {
                  setState(_resetFor);
                  _update(settings.copyWith(tunerInstrument: picked.id));
                }
              },
            ),
            if (instrument.tunings.length > 1)
              RdListRow(
                leading: const RdRowIcon(Icons.tune),
                title: l10n.practiceTunerTuning,
                value: tuningLabel(l10n, tuning!, lang),
                onTap: () async {
                  final picked = await showTunerTuningSheet(context, instrument: instrument, current: tuning);
                  if (picked != null && picked.id != tuning.id) {
                    setState(_resetFor);
                    _update(settings.copyWith(tunerTuning: picked.id));
                  }
                },
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (tuning != null)
          _StringHead(
            instrument: instrument,
            tuning: tuning,
            selected: _string ?? reading?.stringIndex,
            chosen: _string,
            tuned: _tuned,
            onPick:
                (i) => setState(() {
                  _string = _string == i ? null : i;
                  _inTuneFrames = 0;
                }),
          )
        else
          _WindCard(
            instrument: instrument,
            showWritten: settings.showWritten,
            onWritten: (v) => _update(settings.copyWith(showWritten: v)),
          ),
        const SizedBox(height: 16),
        _GaugeCard(
          instrument: instrument,
          reading: reading,
          idleMidi: toneMidi,
          showWritten: settings.showWritten,
          listening: _listening || _tonePlaying,
          problem: _problem,
          onRetry: () {
            setState(() => _problem = null);
            unawaited(_listen());
          },
        ),
        if (instrument.family == TunerFamily.wind) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              for (var i = 0; i < 2; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: _ReferenceButton(
                    title: i == 0 ? l10n.practiceTunerOrchestraA : l10n.practiceTunerBandBb,
                    subtitle: _referenceHint(l10n, instrument, i == 0 ? 9 : 10, lang),
                    selected: _reference == i,
                    onTap: () => setState(() => _reference = i),
                  ),
                ),
              ],
            ],
          ),
        ],
        const SizedBox(height: 20),
        Row(
          children: [
            if (tuning != null) ...[
              Expanded(
                child: RdOutlineButton(
                  label: l10n.practiceTunerAutoString,
                  icon: _string == null ? Icons.check : Icons.hearing_outlined,
                  height: 52,
                  onPressed: () => setState(() => _string = null),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: RdPrimaryButton(
                key: const ValueKey('tuner-tone'),
                label:
                    _tonePlaying
                        ? l10n.practiceTunerStopTone
                        : l10n.practiceTunerPlayNote(_displayName(instrument, toneMidi, settings.showWritten, lang)),
                icon: _tonePlaying ? Icons.stop_rounded : Icons.volume_up_outlined,
                height: 52,
                onPressed: () => _toggleTone(toneMidi),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(l10n.practiceTunerPrivacy, style: RdType.meta(p, size: 12), textAlign: TextAlign.center),
      ],
    );
  }

  String _referenceHint(AppLocalizations l10n, TunerInstrument instrument, int pitchClass, String lang) {
    final sounding = noteName(pitchClass, lang);
    if (!instrument.transposes) return l10n.practiceTunerToneNote(sounding);
    return l10n.practiceTunerYouPlay(noteName(pitchClass + instrument.transposition, lang), sounding);
  }
}

/// Name of [soundingMidi] as the player reads it.
String _displayName(TunerInstrument instrument, int soundingMidi, bool showWritten, String lang) =>
    noteName(showWritten && instrument.transposes ? soundingMidi + instrument.transposition : soundingMidi, lang);

class _StringHead extends StatelessWidget {
  const _StringHead({
    required this.instrument,
    required this.tuning,
    required this.selected,
    required this.chosen,
    required this.tuned,
    required this.onPick,
  });

  final TunerInstrument instrument;
  final TunerTuning tuning;

  /// Highlighted string (chosen or detected).
  final int? selected;

  /// String chosen by a tap.
  final int? chosen;
  final Set<int> tuned;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: headDrawingSize.width,
          height: headDrawingSize.height,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: StringHeadPainter(
                    instrument: instrument,
                    stringCount: tuning.strings.length,
                    selected: selected,
                    stringColor: p.line,
                    selectedColor: p.primary,
                  ),
                ),
              ),
              for (var i = 0; i < tuning.strings.length; i++)
                Positioned(
                  left: pegCenter(instrument, i).dx - 28,
                  top: pegCenter(instrument, i).dy - 28,
                  child: _PegButton(
                    name: noteName(tuning.strings[i], lang),
                    mark: tuned.contains(i) ? '✓' : '${tuning.strings.length - i}',
                    semanticLabel:
                        l10n.practiceTunerTuneString(noteName(tuning.strings[i], lang)) +
                        (tuned.contains(i) ? ', ${l10n.practiceTunerStringTuned}' : ''),
                    selected: selected == i,
                    chosen: chosen == i,
                    tuned: tuned.contains(i),
                    onTap: () => onPick(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PegButton extends StatelessWidget {
  const _PegButton({
    required this.name,
    required this.mark,
    required this.semanticLabel,
    required this.selected,
    required this.chosen,
    required this.tuned,
    required this.onTap,
  });

  final String name;

  /// String number (as string players count: 1 = highest) or ✓.
  final String mark;
  final String semanticLabel;
  final bool selected;
  final bool chosen;
  final bool tuned;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final bg = selected ? p.primary : (tuned ? p.presentSoft : p.surface);
    final fg = selected ? p.onPrimary : (tuned ? p.present : p.text);
    return Semantics(
      button: true,
      selected: chosen,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        color: bg,
        shape: CircleBorder(side: BorderSide(color: selected ? p.primary : (tuned ? p.present : p.line), width: 2)),
        elevation: 1,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 56,
            height: 56,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(name, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: fg, height: 1)),
                const SizedBox(height: 2),
                Text(mark, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: fg, height: 1)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WindCard extends StatelessWidget {
  const _WindCard({required this.instrument, required this.showWritten, required this.onWritten});

  final TunerInstrument instrument;
  final bool showWritten;
  final ValueChanged<bool> onWritten;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RdCard(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: SizedBox(
                  width: 300,
                  height: 100,
                  child: CustomPaint(painter: WindInstrumentPainter(instrument.shape)),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                instrument.family == TunerFamily.chromatic
                    ? l10n.practiceTunerChromaticHint
                    : instrument.transposes
                    ? '${tunerInstrumentLabel(l10n, instrument, lang)} · ${l10n.practiceTunerInKey(noteName(instrument.keyPitchClass, lang))}'
                    : tunerInstrumentLabel(l10n, instrument, lang),
                style: RdType.meta(p, size: 13),
              ),
            ],
          ),
        ),
        if (instrument.transposes) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: RdChoiceChip(
                  label: l10n.practiceTunerWritten,
                  selected: showWritten,
                  onTap: () => onWritten(true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: RdChoiceChip(
                  label: l10n.practiceTunerSounding,
                  selected: !showWritten,
                  onTap: () => onWritten(false),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ReferenceButton extends StatelessWidget {
  const _ReferenceButton({required this.title, required this.subtitle, required this.selected, required this.onTap});

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final fg = selected ? p.onPrimary : p.text;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? p.primary : p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: selected ? p.primary : p.line),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: fg)),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(fontSize: 12, color: fg)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GaugeCard extends StatelessWidget {
  const _GaugeCard({
    required this.instrument,
    required this.reading,
    required this.idleMidi,
    required this.showWritten,
    required this.listening,
    required this.problem,
    required this.onRetry,
  });

  final TunerInstrument instrument;
  final TunerReading? reading;
  final int idleMidi;
  final bool showWritten;
  final bool listening;
  final MicrophoneProblem? problem;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final r = reading;

    if (problem != null) {
      return RdCard(
        child: Column(
          children: [
            Icon(Icons.mic_off_outlined, size: 36, color: p.text2),
            const SizedBox(height: 8),
            Text(
              problem == MicrophoneProblem.denied ? l10n.practiceTunerMicDenied : l10n.practiceTunerMicUnavailable,
              style: RdType.body(p),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            RdOutlineButton(label: l10n.practiceTunerRetry, icon: Icons.refresh, onPressed: onRetry),
          ],
        ),
      );
    }

    final midi = r?.targetMidi ?? idleMidi;
    final transposed = instrument.transposes;
    final big = _displayName(instrument, midi, showWritten, lang);
    final hz = r == null ? '' : l10n.practiceTunerHz(r.hz.toStringAsFixed(1).replaceAll('.', lang == 'de' ? ',' : '.'));
    final other =
        !transposed
            ? hz
            : '${showWritten ? l10n.practiceTunerSoundsAs(noteName(midi, lang)) : l10n.practiceTunerWrittenAs(noteName(midi + instrument.transposition, lang))}'
                '${hz.isEmpty ? '' : ' · $hz'}';

    final String status;
    final Color statusColor;
    if (r == null) {
      status = l10n.practiceTunerListen;
      statusColor = p.text2;
    } else if (r.inTune) {
      status = l10n.practiceTunerInTune;
      statusColor = p.present;
    } else {
      final low = r.cents < 0;
      final hint =
          instrument.family == TunerFamily.wind
              ? (low ? l10n.practiceTunerPushIn : l10n.practiceTunerPullOut)
              : instrument.hasStrings
              ? (low ? l10n.practiceTunerTighten : l10n.practiceTunerLoosen)
              : null;
      status =
          '${low ? l10n.practiceTunerTooLow : l10n.practiceTunerTooHigh} · '
          '${l10n.practiceTunerCents('${low ? '' : '+'}${r.cents.round()}')}'
          '${hint == null ? '' : '\n$hint'}';
      statusColor = p.absent;
    }

    return RdCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Semantics(
        label: l10n.practiceTunerGauge,
        value: '$big, $status',
        liveRegion: true,
        child: Column(
          children: [
            ExcludeSemantics(
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: r?.cents ?? 0),
                duration: const Duration(milliseconds: 120),
                builder:
                    (context, cents, _) => SizedBox(
                      width: 300,
                      height: 130,
                      child: CustomPaint(
                        painter: TunerGaugePainter(
                          cents: r == null ? null : cents,
                          active: listening,
                          track: p.track,
                          tick: p.text2,
                          needle: r != null && r.inTune ? p.present : p.text,
                          good: p.present,
                        ),
                      ),
                    ),
              ),
            ),
            const SizedBox(height: 4),
            ExcludeSemantics(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    big,
                    key: const ValueKey('tuner-note'),
                    style: TextStyle(
                      fontSize: 46,
                      fontWeight: FontWeight.w700,
                      height: 1,
                      color: r == null ? p.text2 : p.text,
                    ),
                  ),
                  if (other.isNotEmpty) ...[
                    const SizedBox(width: 10),
                    Flexible(child: Text(other, style: RdType.meta(p))),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
            ExcludeSemantics(
              child: Text(
                status,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: statusColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
