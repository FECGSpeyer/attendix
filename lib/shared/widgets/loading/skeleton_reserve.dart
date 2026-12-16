import 'package:flutter/material.dart';

import 'skeleton_base.dart';

/// Keeps the space of [sizer] while its real content is not there.
///
/// [sizer] is laid out but not painted (and hidden from screen readers), so
/// the slot is exactly as high as the content will be, at every text scale.
/// While [loading], a shimmer bar of [barWidth] sits in the slot; otherwise
/// the slot stays empty. Swap this for the real content once it is loaded:
/// nothing below it moves.
class SkeletonReserve extends StatelessWidget {
  const SkeletonReserve({
    super.key,
    required this.sizer,
    this.loading = true,
    this.barWidth = 150,
    this.barHeight = 12,
  });

  /// A stand-in shaped like the loaded content (e.g. the same text style).
  final Widget sizer;

  /// Shimmer while true; an empty slot of the same size when false.
  final bool loading;

  final double barWidth;
  final double barHeight;

  @override
  Widget build(BuildContext context) {
    // At least as wide as the bar (a short stand-in would cut it off), never
    // wider than the parent allows.
    return ConstrainedBox(
      constraints: BoxConstraints(minWidth: barWidth),
      child: Stack(
        children: [
          ExcludeSemantics(
            child: Visibility(
              visible: false,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: sizer,
            ),
          ),
          if (loading)
            Positioned.fill(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: SkeletonBase(
                  key: const Key('skeleton-reserve-bar'),
                  width: barWidth,
                  height: barHeight,
                  borderRadius: BorderRadius.circular(barHeight / 2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
