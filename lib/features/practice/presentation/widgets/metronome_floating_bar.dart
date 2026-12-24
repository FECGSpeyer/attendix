import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/l10n.dart';
import '../../data/metronome_controller.dart';
import '../../data/metronome_engine.dart';
import '../../data/practice_settings.dart';
import 'metronome_beat_dots.dart';
import 'metronome_labels.dart';

/// Dark bar at the bottom of the Noten while the metronome of a Werk was
/// started: beat dots, tempo, −/+ and play / stop. Nothing otherwise.
class MetronomeFloatingBar extends ConsumerWidget {
  const MetronomeFloatingBar({super.key});

  static const _bg = Color(0xFF222428);
  static const _button = Color(0xFF3A3D43);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final m = ref.watch(metronomeControllerProvider);
    if (m.song == null || !m.started) return const SizedBox.shrink();
    final controller = ref.read(metronomeControllerProvider.notifier);
    final accent = ref.watch(practiceSettingsProvider.select((s) => s.accent));
    final primary = Theme.of(context).colorScheme.primary;

    Widget round(IconData icon, String label, VoidCallback? onTap, {Color? color}) => Tooltip(
      message: label,
      child: Material(
        color: color ?? _button,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, color: onTap == null ? Colors.white38 : Colors.white, semanticLabel: label),
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Material(
            key: const ValueKey('metronome-floating-bar'),
            color: _bg,
            elevation: 6,
            shape: const StadiumBorder(),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
              child: Row(
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: MetronomeBeatBuilder(
                        builder:
                            (context, beat) => MetronomeBeatDots(
                              count: m.pulse.beats,
                              current: beat,
                              accent: accent,
                              size: 10,
                              gap: 6,
                              onDark: true,
                            ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: Text(
                      metronomeTempoLabel(l10n, m.bpm, m.meter, m.beat),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  round(Icons.remove, l10n.practiceSlower, m.bpm > metronomeMinBpm ? () => controller.setBpm(m.bpm - 1) : null),
                  const SizedBox(width: 6),
                  round(Icons.add, l10n.practiceFaster, m.bpm < metronomeMaxBpm ? () => controller.setBpm(m.bpm + 1) : null),
                  const SizedBox(width: 6),
                  round(
                    m.running ? Icons.stop_rounded : Icons.play_arrow_rounded,
                    m.running ? l10n.practiceSongStop : l10n.practiceStart,
                    () => controller.toggle(),
                    color: primary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
