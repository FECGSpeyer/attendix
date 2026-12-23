import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/services/audio_player/audio_player_service.dart' show audioPlayerFactoryProvider;
import '../../../../core/theme/design_theme.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/components/components.dart';
import '../../data/metronome_engine.dart';
import '../../data/metronome_player.dart';
import '../../data/practice_settings.dart';

/// Name of a click sound.
String metronomeSoundName(AppLocalizations l10n, MetronomeSound sound) => switch (sound) {
      MetronomeSound.click => l10n.practiceSoundClick,
      MetronomeSound.wood => l10n.practiceSoundWood,
      MetronomeSound.beep => l10n.practiceSoundBeep,
    };

String _subdivisionName(AppLocalizations l10n, MetronomeSubdivision s) => switch (s) {
      MetronomeSubdivision.quarter => l10n.practiceSubQuarter,
      MetronomeSubdivision.eighth => l10n.practiceSubEighth,
      MetronomeSubdivision.triplet => l10n.practiceSubTriplet,
      MetronomeSubdivision.sixteenth => l10n.practiceSubSixteenth,
    };

/// Ich › Üben › Metronom: tempo, time signature, subdivision, sound; the
/// last setting is kept on this device.
class MetronomePage extends ConsumerStatefulWidget {
  const MetronomePage({super.key});

  @override
  ConsumerState<MetronomePage> createState() => _MetronomePageState();
}

class _MetronomePageState extends ConsumerState<MetronomePage> with SingleTickerProviderStateMixin {
  late final MetronomePlayer _player;
  late final Ticker _ticker = createTicker(_onTick);
  final _tap = TapTempo();
  MetronomeLoop? _loop;
  bool _running = false;
  int _beat = -1;

  /// Slider value while dragging (the loop is rebuilt when it ends).
  double? _dragBpm;
  Timer? _restartDebounce;

  PracticeSettings get _settings => ref.read(practiceSettingsProvider);

  @override
  void initState() {
    super.initState();
    _player = MetronomePlayer(ref.read(audioPlayerFactoryProvider));
  }

  @override
  void dispose() {
    _restartDebounce?.cancel();
    _ticker.dispose();
    unawaited(_player.dispose());
    super.dispose();
  }

  void _onTick(Duration _) {
    final loop = _loop;
    if (loop == null || !_running) return;
    final beat = loop.beatAt(_player.position);
    if (beat != _beat) setState(() => _beat = beat);
  }

  MetronomeLoop _buildLoop(PracticeSettings s) => buildMetronomeLoop(
        bpm: s.bpm,
        meter: s.meter,
        subdivision: s.subdivision,
        accent: s.accent,
        sound: s.sound,
      );

  Future<void> _start() async {
    final l10n = context.l10n;
    try {
      final loop = _buildLoop(_settings);
      setState(() {
        _running = true;
        _loop = loop;
        _beat = -1;
      });
      await _player.play(loop);
      if (!_ticker.isActive) _ticker.start();
    } catch (_) {
      if (!mounted) return;
      setState(() => _running = false);
      ToastHelper.showError(context, l10n.practiceStartError);
    }
  }

  Future<void> _stop() async {
    _restartDebounce?.cancel();
    _ticker.stop();
    setState(() {
      _running = false;
      _beat = -1;
    });
    try {
      await _player.stop();
    } catch (_) {
      // Nothing to stop.
    }
  }

  /// Saves [next]; a running metronome continues with it (briefly debounced
  /// so a row of +/- taps does not restart the audio each time).
  void _change(PracticeSettings next) {
    unawaited(ref.read(practiceSettingsProvider.notifier).update(next));
    if (!_running) return;
    _restartDebounce?.cancel();
    _restartDebounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted && _running) unawaited(_start());
    });
  }

  void _setBpm(num bpm) => _change(_settings.copyWith(bpm: clampBpm(bpm)));

  void _onTap() {
    try {
      HapticFeedback.selectionClick();
    } catch (_) {
      // No haptics on this platform.
    }
    final bpm = _tap.tap(DateTime.now());
    if (bpm != null) _setBpm(bpm);
  }

  Future<void> _pickSound() async {
    final l10n = context.l10n;
    final current = _settings.sound;
    final picked = await showModalBottomSheet<MetronomeSound>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      backgroundColor: context.rd.bg,
      builder: (sheet) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: RdGroupedList(
            children: [
              for (final sound in MetronomeSound.values)
                RdListRow(
                  title: metronomeSoundName(l10n, sound),
                  selected: sound == current,
                  showChevron: false,
                  trailing: sound == current ? Icon(Icons.check, color: sheet.rd.primary) : null,
                  onTap: () => Navigator.of(sheet).pop(sound),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked != null && picked != current) _change(_settings.copyWith(sound: picked));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final s = ref.watch(practiceSettingsProvider);
    final bpm = (_dragBpm ?? s.bpm.toDouble()).round();

    return RdPage(
      children: [
        RdBackLink(
          label: l10n.redesignTabMe,
          onTap: () => context.canPop() ? context.pop() : context.go(RedesignRoutes.me),
        ),
        const SizedBox(height: 4),
        Semantics(
          header: true,
          child: Text(l10n.practiceMetronome, style: RdType.largeTitle(p)),
        ),
        const SizedBox(height: 18),
        RdCard(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
          child: Column(
            children: [
              _BeatDots(count: s.meter.beats, current: _running ? _beat : -1, accent: s.accent),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _RoundButton(
                    icon: Icons.remove,
                    label: l10n.practiceSlower,
                    onPressed: bpm > metronomeMinBpm ? () => _setBpm(bpm - 1) : null,
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          '$bpm',
                          key: const ValueKey('metronome-bpm'),
                          style: TextStyle(
                            fontSize: 72,
                            fontWeight: FontWeight.w700,
                            height: 1,
                            letterSpacing: -2,
                            color: p.text,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text('${l10n.practiceBpm} · ${tempoMarking(bpm)}', style: RdType.meta(p)),
                      ],
                    ),
                  ),
                  _RoundButton(
                    icon: Icons.add,
                    label: l10n.practiceFaster,
                    onPressed: bpm < metronomeMaxBpm ? () => _setBpm(bpm + 1) : null,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Semantics(
                label: l10n.practiceTempo,
                child: Slider(
                  value: bpm.toDouble(),
                  min: metronomeMinBpm.toDouble(),
                  max: metronomeMaxBpm.toDouble(),
                  activeColor: p.primary,
                  label: '$bpm',
                  onChanged: (v) => setState(() => _dragBpm = v),
                  onChangeEnd: (v) {
                    setState(() => _dragBpm = null);
                    _setBpm(v);
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        RdGroupLabel(l10n.practiceMeter),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final meter in MetronomeMeter.values)
              RdChoiceChip(
                label: meter.label,
                selected: meter == s.meter,
                onTap: () => _change(s.copyWith(meter: meter)),
              ),
          ],
        ),
        const SizedBox(height: 20),
        RdGroupLabel(l10n.practiceSubdivision),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final sub in MetronomeSubdivision.values)
              RdChoiceChip(
                label: _subdivisionName(l10n, sub),
                selected: sub == s.subdivision,
                onTap: () => _change(s.copyWith(subdivision: sub)),
              ),
          ],
        ),
        const SizedBox(height: 20),
        RdGroupedList(
          children: [
            RdListRow(
              leading: const RdRowIcon(Icons.music_note_outlined),
              title: l10n.practiceSound,
              value: metronomeSoundName(l10n, s.sound),
              onTap: _pickSound,
            ),
            RdSwitchRow(
              title: l10n.practiceAccent,
              value: s.accent,
              onChanged: (v) => _change(s.copyWith(accent: v)),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              flex: 2,
              child: Tooltip(
                message: l10n.practiceTapHint,
                child: RdOutlineButton(
                  label: l10n.practiceTap,
                  icon: Icons.touch_app_outlined,
                  height: 56,
                  onPressed: _onTap,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: RdPrimaryButton(
                key: const ValueKey('metronome-start'),
                label: _running ? l10n.practiceStop : l10n.practiceStart,
                icon: _running ? Icons.stop_rounded : Icons.play_arrow_rounded,
                height: 56,
                onPressed: _running ? _stop : _start,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.label, required this.onPressed});

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return Tooltip(
      message: label,
      child: Material(
        color: p.soft,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 52,
            height: 52,
            child: Icon(icon, color: onPressed == null ? p.text2 : p.softText, semanticLabel: label),
          ),
        ),
      ),
    );
  }
}

/// One dot per beat; the first one larger when it is accented. The dot of
/// the sounding beat fills.
class _BeatDots extends StatelessWidget {
  const _BeatDots({required this.count, required this.current, required this.accent});

  final int count;
  final int current;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    return Semantics(
      label: current >= 0 ? l10n.practiceBeatOf(current + 1, count) : null,
      liveRegion: false,
      child: SizedBox(
        height: 28,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < count; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 60),
                  width: i == 0 && accent ? 24 : 18,
                  height: i == 0 && accent ? 24 : 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i == current ? p.primary : p.surface,
                    border: Border.all(color: i == 0 && accent ? p.primary : p.line, width: 2),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
