import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/design_theme.dart';
import '../../../../l10n/l10n.dart';
import '../../data/metronome_controller.dart';

/// Rebuilds with the beat of the bar that sounds now (-1 when stopped).
class MetronomeBeatBuilder extends ConsumerStatefulWidget {
  const MetronomeBeatBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, int beat) builder;

  @override
  ConsumerState<MetronomeBeatBuilder> createState() => _MetronomeBeatBuilderState();
}

class _MetronomeBeatBuilderState extends ConsumerState<MetronomeBeatBuilder> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  int _beat = -1;

  void _onTick(Duration _) {
    final beat = ref.read(metronomeControllerProvider.notifier).currentBeat;
    if (beat != _beat) setState(() => _beat = beat);
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final running = ref.watch(metronomeControllerProvider.select((s) => s.running));
    if (running && !_ticker.isActive) {
      _ticker.start();
    } else if (!running && _ticker.isActive) {
      _ticker.stop();
      _beat = -1;
    }
    return widget.builder(context, running ? _beat : -1);
  }
}

/// One dot per beat; the first one larger when it is accented. The dot of
/// the sounding beat fills.
class MetronomeBeatDots extends StatelessWidget {
  const MetronomeBeatDots({
    super.key,
    required this.count,
    required this.current,
    required this.accent,
    this.size = 18,
    this.gap = 12,
    this.onDark = false,
  });

  final int count;
  final int current;
  final bool accent;
  final double size;
  final double gap;

  /// On a dark bar (Noten): light dots.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final big = size * 4 / 3;
    final filled = onDark ? p.primary.withValues(alpha: 0.9) : p.primary;
    return Semantics(
      label: current >= 0 ? l10n.practiceBeatOf(current + 1, count) : null,
      child: SizedBox(
        height: big + 4,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < count; i++)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: gap / 2),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 60),
                  width: i == 0 && accent ? big : size,
                  height: i == 0 && accent ? big : size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i == current ? filled : (onDark ? Colors.transparent : p.surface),
                    border: Border.all(
                      color: i == current
                          ? filled
                          : onDark
                          ? Colors.white54
                          : (i == 0 && accent ? p.primary : p.line),
                      width: 2,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
