import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/design_theme.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../../data/models/song/song.dart';
import '../../../../l10n/l10n.dart';
import '../../data/metronome_controller.dart';
import '../../data/metronome_engine.dart';
import '../../data/practice_settings.dart';
import 'metronome_beat_dots.dart';
import 'metronome_labels.dart';

/// Whether the Werk page shows the metronome row: the Werk has a tempo and
/// the person did not hide the practice tools ("Ausblenden").
bool showSongMetronome(Song song, PracticeToolsMode mode) =>
    mode != PracticeToolsMode.hide && MetronomeSongTempo.of(song) != null;

/// Keeps the metronome of a Werk while its page is open: it stops when the
/// page closes (back to the list), not when the Noten or the big metronome
/// open on top.
class SongMetronomeScope extends ConsumerStatefulWidget {
  const SongMetronomeScope({super.key, required this.songId, required this.child});

  final int songId;
  final Widget child;

  @override
  ConsumerState<SongMetronomeScope> createState() => _SongMetronomeScopeState();
}

class _SongMetronomeScopeState extends ConsumerState<SongMetronomeScope> {
  late final MetronomeController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ref.read(metronomeControllerProvider.notifier);
  }

  @override
  void didUpdateWidget(SongMetronomeScope old) {
    super.didUpdateWidget(old);
    if (old.songId != widget.songId) {
      final id = old.songId;
      scheduleMicrotask(() => _controller.closeSong(id));
    }
  }

  @override
  void dispose() {
    // Providers do not change while the tree finishes a frame.
    final id = widget.songId;
    scheduleMicrotask(() => _controller.closeSong(id));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// "Metronom · 92 BPM · 4/4 · Andante" with play / stop under the own part
/// (or the recordings) of a Werk. While it runs it opens: beat dots, −/+,
/// and a button to the big metronome.
class SongMetronomeRow extends ConsumerWidget {
  const SongMetronomeRow({super.key, required this.song});

  final Song song;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final tempo = MetronomeSongTempo.of(song);
    if (tempo == null) return const SizedBox.shrink();
    final m = ref.watch(metronomeControllerProvider);
    final controller = ref.read(metronomeControllerProvider.notifier);
    final accent = ref.watch(practiceSettingsProvider.select((s) => s.accent));
    final mine = m.song?.songId == tempo.songId;
    final running = mine && m.running;
    final bpm = mine ? m.bpm : tempo.bpm;
    final meter = mine ? m.meter : tempo.meter;
    final beat = mine ? m.beat : tempo.beat;
    final detail = '${metronomeTempoLabel(l10n, bpm, meter, beat)} · ${tempoMarking(bpm, beat)}';

    Future<void> toggle() async {
      if (running) {
        controller.stop();
        return;
      }
      controller.openSong(tempo);
      final ok = await controller.start();
      if (!ok && context.mounted) ToastHelper.showError(context, l10n.practiceStartError);
    }

    void openLarge() {
      controller.openSong(tempo);
      unawaited(context.push(RedesignRoutes.workMetronome(tempo.songId)));
    }

    final row = InkWell(
      key: const ValueKey('song-metronome-row'),
      onTap: running ? openLarge : toggle,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        child: Row(
          children: [
            Semantics(
              container: true,
              button: true,
              label: running ? l10n.practiceSongStop : l10n.practiceSongStart,
              excludeSemantics: true,
              child: Tooltip(
                message: running ? l10n.practiceSongStop : l10n.practiceSongStart,
                child: Material(
                  color: running ? p.primary : p.soft,
                  shape: const CircleBorder(),
                  child: InkWell(
                    key: const ValueKey('song-metronome-toggle'),
                    customBorder: const CircleBorder(),
                    onTap: toggle,
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(
                        running ? Icons.stop_rounded : Icons.play_arrow,
                        color: running ? p.onPrimary : p.softText,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.practiceMetronome,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: p.text),
                  ),
                  Text(
                    detail,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: running ? FontWeight.w600 : FontWeight.w400,
                      color: running ? p.link : p.text2,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              key: const ValueKey('song-metronome-open'),
              tooltip: l10n.practiceSongOpenLarge,
              icon: Icon(Icons.open_in_full, color: p.link, size: 20),
              onPressed: openLarge,
            ),
          ],
        ),
      ),
    );
    if (!running) return row;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row,
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          child: Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: MetronomeBeatBuilder(
                      builder:
                          (context, current) => MetronomeBeatDots(
                            count: m.pulse.beats,
                            current: current,
                            accent: accent,
                            size: 14,
                            gap: 8,
                          ),
                    ),
                  ),
                ),
              ),
              _SmallRound(
                icon: Icons.remove,
                label: l10n.practiceSlower,
                onTap: m.bpm > metronomeMinBpm ? () => controller.setBpm(m.bpm - 1) : null,
              ),
              const SizedBox(width: 8),
              _SmallRound(
                icon: Icons.add,
                label: l10n.practiceFaster,
                onTap: m.bpm < metronomeMaxBpm ? () => controller.setBpm(m.bpm + 1) : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SmallRound extends StatelessWidget {
  const _SmallRound({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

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
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, color: onTap == null ? p.text2 : p.softText, semanticLabel: label),
          ),
        ),
      ),
    );
  }
}
