import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/providers/song_providers.dart' show songByIdProvider;
import '../../../../core/theme/design_theme.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/components/components.dart';
import '../../data/metronome_controller.dart';
import '../../data/metronome_engine.dart';
import '../../data/practice_settings.dart';
import '../widgets/metronome_beat_dots.dart';
import '../widgets/metronome_labels.dart';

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
///
/// With [songId] (Werk › Metronom) it plays the Werk's tempo: "Langsamer
/// üben" and "Zurück zu …" on top, changes last for this session only and
/// the sound keeps playing when the page closes (until the Werk closes).
class MetronomePage extends ConsumerStatefulWidget {
  const MetronomePage({super.key, this.songId});

  final int? songId;

  @override
  ConsumerState<MetronomePage> createState() => _MetronomePageState();
}

class _MetronomePageState extends ConsumerState<MetronomePage> {
  late final MetronomeController _controller;
  final _tap = TapTempo();

  /// Slider value while dragging (the loop is rebuilt when it ends).
  double? _dragBpm;

  PracticeSettings get _settings => ref.read(practiceSettingsProvider);

  @override
  void initState() {
    super.initState();
    _controller = ref.read(metronomeControllerProvider.notifier);
    // Providers change after the first frame, not while building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.songId == null) _controller.openOwn();
    });
  }

  @override
  void dispose() {
    final controller = _controller;
    final songId = widget.songId;
    scheduleMicrotask(() => controller.closePage(songId));
    super.dispose();
  }

  Future<void> _toggle() async {
    final l10n = context.l10n;
    final ok = await _controller.toggle();
    if (!ok && mounted) ToastHelper.showError(context, l10n.practiceStartError);
  }

  void _setBpm(num bpm) => _controller.setBpm(bpm);

  /// Subdivision, accent or sound: stored on the device for both modes.
  void _changeSettings(PracticeSettings next) {
    unawaited(ref.read(practiceSettingsProvider.notifier).update(next));
    _controller.settingsChanged();
  }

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
      builder:
          (sheet) => SafeArea(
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
    if (picked != null && picked != current) _changeSettings(_settings.copyWith(sound: picked));
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      final id = widget.songId;
      context.go(id == null ? RedesignRoutes.me : RedesignRoutes.work(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final settings = ref.watch(practiceSettingsProvider);
    final m = ref.watch(metronomeControllerProvider);
    final songId = widget.songId;
    // Opened by a link or after a reload: take the Werk's tempo first.
    if (songId != null && m.song?.songId != songId) {
      final song = ref.watch(songByIdProvider(songId)).valueOrNull;
      final tempo = song == null ? null : MetronomeSongTempo.of(song);
      if (tempo != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _controller.openSong(tempo);
        });
      }
    }
    final song = songId != null && m.song?.songId == songId ? m.song : null;
    final bpm = (_dragBpm ?? m.bpm.toDouble()).round();
    final pulse = m.pulse;
    final meters = [...MetronomeMeter.common, if (!MetronomeMeter.common.contains(m.meter)) m.meter];

    return RdPage(
      children: [
        RdBackLink(label: songId == null ? l10n.redesignTabMe : (song?.songName ?? l10n.practiceSongBackToWork), onTap: _back),
        const SizedBox(height: 4),
        Semantics(header: true, child: Text(l10n.practiceMetronome, style: RdType.largeTitle(p))),
        const SizedBox(height: 18),
        if (song != null) ...[
          _SongTempoCard(
            key: const ValueKey('metronome-song-tempo'),
            song: song,
            state: m,
            onPercent: (percent) => _setBpm(song.bpm * percent / 100),
            onReset: _controller.resetToSong,
          ),
          const SizedBox(height: 12),
        ],
        RdCard(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
          child: Column(
            children: [
              MetronomeBeatBuilder(
                builder:
                    (context, beat) => MetronomeBeatDots(
                      count: pulse.beats,
                      current: beat,
                      accent: settings.accent,
                      size: pulse.beats > 6 ? 12 : 18,
                      gap: pulse.beats > 6 ? 8 : 12,
                    ),
              ),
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
                        Text(
                          [
                            m.meter.beatOptions.contains(m.beat)
                                ? '${l10n.practiceBpm} (${metronomeBeatName(l10n, m.beat!)})'
                                : l10n.practiceBpm,
                            tempoMarking(bpm, m.beat),
                          ].join(' · '),
                          textAlign: TextAlign.center,
                          style: RdType.meta(p),
                        ),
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
            for (final meter in meters)
              RdChoiceChip(
                label: meter.label,
                selected: meter == m.meter,
                onTap: () => _controller.setMeter(meter, beat: m.beat),
              ),
          ],
        ),
        if (m.meter.beatOptions.isNotEmpty && song != null) ...[
          const SizedBox(height: 20),
          RdGroupLabel(l10n.practiceBeatUnit),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final beat in m.meter.beatOptions)
                RdChoiceChip(
                  label: metronomeBeatName(l10n, beat),
                  selected: beat == (m.beat ?? m.meter.defaultBeat),
                  onTap: () => _controller.setMeter(m.meter, beat: beat),
                ),
            ],
          ),
        ],
        const SizedBox(height: 20),
        RdGroupLabel(l10n.practiceSubdivision),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final sub in MetronomeSubdivision.values)
              RdChoiceChip(
                label: _subdivisionName(l10n, sub),
                selected: sub == settings.subdivision,
                onTap: () => _changeSettings(settings.copyWith(subdivision: sub)),
              ),
          ],
        ),
        const SizedBox(height: 20),
        RdGroupedList(
          children: [
            RdListRow(
              leading: const RdRowIcon(Icons.music_note_outlined),
              title: l10n.practiceSound,
              value: metronomeSoundName(l10n, settings.sound),
              onTap: _pickSound,
            ),
            RdSwitchRow(
              title: l10n.practiceAccent,
              value: settings.accent,
              onChanged: (v) => _changeSettings(settings.copyWith(accent: v)),
            ),
          ],
        ),
        if (song != null) ...[
          const SizedBox(height: 12),
          Text(l10n.practiceSongSessionHint, style: RdType.meta(p)),
        ],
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
                label: m.running ? l10n.practiceStop : l10n.practiceStart,
                icon: m.running ? Icons.stop_rounded : Icons.play_arrow_rounded,
                height: 56,
                onPressed: _toggle,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// "Werktempo 92 BPM · 4/4" with "Zurück zu 92" after a change, and
/// "Langsamer üben" in steps of the Werk's tempo.
class _SongTempoCard extends StatelessWidget {
  const _SongTempoCard({super.key, required this.song, required this.state, required this.onPercent, required this.onReset});

  static const percents = [60, 75, 90, 100];

  final MetronomeSongTempo song;
  final MetronomeState state;
  final ValueChanged<int> onPercent;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    return RdCard(
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.practiceSongTempo(metronomeTempoLabel(l10n, song.bpm, song.meter, song.beat)),
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.text),
                ),
              ),
              if (state.changedFromSong)
                RdTextLink(label: l10n.practiceBackToSongTempo(song.bpm), onTap: onReset)
              else
                const SizedBox(height: 44),
            ],
          ),
          const SizedBox(height: 4),
          Text(l10n.practiceSlowerPractice, style: RdType.meta(p, size: 12)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final percent in percents)
                RdChoiceChip(
                  label: '$percent %',
                  selected:
                      state.meter == song.meter &&
                      state.bpm == clampBpm(song.bpm * percent / 100),
                  onTap: () => onPercent(percent),
                ),
            ],
          ),
        ],
      ),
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
