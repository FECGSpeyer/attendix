import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/tuner_instruments.dart';

/// Drawn illustrations of the Stimmgerät (own vector drawings, no images).

/// Size of the string instrument drawing; peg buttons use the same
/// coordinates.
const Size headDrawingSize = Size(320, 250);
const double _nutY = 226;
const double _pegButtonSize = 56;
const double _leftPegX = 38;
const double _rightPegX = 282;

/// Height of the peg rows, nut first, for [count] pegs on one side.
List<double> _pegRows(int count) => switch (count) {
  1 => const [110],
  2 => const [150, 70],
  _ => const [168, 108, 48],
};

/// Centre of the peg button of string [index].
Offset pegCenter(TunerInstrument instrument, int index) {
  final left = instrument.leftPegs.indexOf(index);
  if (left >= 0) return Offset(_leftPegX, _pegRows(instrument.leftPegs.length)[left]);
  final right = instrument.rightPegs.indexOf(index);
  return Offset(_rightPegX, _pegRows(instrument.rightPegs.length)[math.max(0, right)]);
}

bool _isWoodHead(TunerInstrument i) => i.id != 'guitar' && i.id != 'bass_guitar';

/// Head of a string instrument: scroll and pegbox (bowed strings) or a
/// flat head with tuners; strings run from the nut to their pegs.
class StringHeadPainter extends CustomPainter {
  StringHeadPainter({
    required this.instrument,
    required this.stringCount,
    required this.selected,
    required this.stringColor,
    required this.selectedColor,
  });

  final TunerInstrument instrument;
  final int stringCount;
  final int? selected;
  final Color stringColor;
  final Color selectedColor;

  bool get _scroll => instrument.shape == TunerShape.scroll;

  /// Inner edge of the head at height [y] on the left or right.
  double _edge(double y, {required bool left}) {
    if (_scroll) {
      // Pegbox widens towards the nut.
      final half = 18 + (y - 40) / (_nutY - 40) * 10;
      return left ? 160 - half : 160 + half;
    }
    final half = instrument.leftPegs.length + instrument.rightPegs.length > 4 ? 52.0 : 44.0;
    return left ? 160 - half : 160 + half;
  }

  Offset _post(int index) {
    final peg = pegCenter(instrument, index);
    final left = peg.dx < 160;
    final x =
        _scroll ? (left ? 156.0 : 164.0) : (left ? _edge(peg.dy, left: true) + 16 : _edge(peg.dy, left: false) - 16);
    return Offset(x, peg.dy);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final wood = Paint()..color = const Color(0xFFB9844F);
    final woodDark = Paint()..color = const Color(0xFF8A6239);
    final outline =
        Paint()
          ..color = const Color(0xFF6E4C2B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2;
    final metal = Paint()..color = const Color(0xFF9EA3AB);
    final metalLight = Paint()..color = const Color(0xFFD8DBE0);

    // Peg stems between the buttons and the head.
    for (var i = 0; i < stringCount; i++) {
      final peg = pegCenter(instrument, i);
      final left = peg.dx < 160;
      final from = left ? peg.dx + _pegButtonSize / 2 - 4 : _edge(peg.dy, left: false);
      final to = left ? _edge(peg.dy, left: true) : peg.dx - _pegButtonSize / 2 + 4;
      canvas.drawRRect(
        RRect.fromLTRBR(math.min(from, to), peg.dy - 4, math.max(from, to), peg.dy + 4, const Radius.circular(4)),
        _scroll ? woodDark : metal,
      );
    }

    if (_scroll) {
      // Scroll.
      canvas.drawCircle(const Offset(160, 22), 18, wood);
      canvas.drawCircle(const Offset(160, 22), 18, outline);
      canvas.drawCircle(const Offset(160, 22), 8, outline);
      final box =
          Path()
            ..moveTo(_edge(40, left: true), 40)
            ..lineTo(_edge(40, left: false), 40)
            ..lineTo(_edge(_nutY, left: false), _nutY)
            ..lineTo(_edge(_nutY, left: true), _nutY)
            ..close();
      canvas.drawPath(box, wood);
      canvas.drawPath(box, outline);
      // Opening of the pegbox.
      final inner =
          Path()
            ..moveTo(_edge(48, left: true) + 7, 48)
            ..lineTo(_edge(48, left: false) - 7, 48)
            ..lineTo(_edge(_nutY - 4, left: false) - 7, _nutY - 4)
            ..lineTo(_edge(_nutY - 4, left: true) + 7, _nutY - 4)
            ..close();
      canvas.drawPath(inner, Paint()..color = const Color(0xFF4A2F17));
    } else {
      final top = 8.0;
      final bottom = 200.0;
      final l = _edge(100, left: true), r = _edge(100, left: false);
      final head =
          Path()
            ..moveTo(l, top + 10)
            ..quadraticBezierTo(160, top - 6, r, top + 10)
            ..lineTo(r, bottom)
            ..quadraticBezierTo(160, bottom + 8, l, bottom)
            ..close();
      final headPaint = Paint()..color = _isWoodHead(instrument) ? const Color(0xFFC08F5A) : const Color(0xFF3A3F47);
      canvas.drawPath(head, headPaint);
      canvas.drawPath(
        head,
        Paint()
          ..color = _isWoodHead(instrument) ? const Color(0xFF8A6239) : const Color(0xFF22262B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      // Neck.
      canvas.drawRect(const Rect.fromLTRB(128, 200, 192, _nutY), Paint()..color = const Color(0xFF6B4A2B));
    }

    // Nut and fingerboard.
    canvas.drawRRect(
      RRect.fromLTRBR(126, _nutY, 194, _nutY + 7, const Radius.circular(2)),
      Paint()..color = const Color(0xFFF1E8D8),
    );
    canvas.drawRect(Rect.fromLTRB(128, _nutY + 7, 192, size.height), Paint()..color = const Color(0xFF2B2B2B));

    // Strings from the nut to the posts.
    final nutWidth = _scroll ? 36.0 : 56.0;
    for (var i = 0; i < stringCount; i++) {
      final x = stringCount == 1 ? 160.0 : 160 - nutWidth / 2 + nutWidth * i / (stringCount - 1);
      final post = _post(i);
      final isSelected = selected == i;
      canvas.drawLine(
        Offset(x, size.height),
        post,
        Paint()
          ..color = isSelected ? selectedColor : stringColor
          ..strokeWidth = isSelected ? 3 : 1.2 + (stringCount - i) * 0.2
          ..strokeCap = StrokeCap.round,
      );
      if (!_scroll) {
        canvas.drawCircle(post, 6, metalLight);
        canvas.drawCircle(
          post,
          6,
          Paint()
            ..color = const Color(0xFF7D828A)
            ..style = PaintingStyle.stroke,
        );
      }
    }
  }

  @override
  bool shouldRepaint(StringHeadPainter old) =>
      old.instrument != instrument ||
      old.stringCount != stringCount ||
      old.selected != selected ||
      old.stringColor != stringColor ||
      old.selectedColor != selectedColor;
}

/// Side view of a wind instrument, drawn into a 300×100 box.
class WindInstrumentPainter extends CustomPainter {
  WindInstrumentPainter(this.shape);

  final TunerShape shape;

  static const _brass = Color(0xFFC99A3B);
  static const _brassDark = Color(0xFF9C7426);
  static const _black = Color(0xFF2F2F2F);
  static const _silver = Color(0xFFC9CED6);
  static const _silverDark = Color(0xFF8D939C);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 300, size.height / 100);
    final fill = Paint();
    final stroke =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5;
    void keys(List<double> xs, double y, Color color) {
      for (final x in xs) {
        canvas.drawCircle(Offset(x, y), 4.5, fill..color = color);
      }
    }

    switch (shape) {
      case TunerShape.flute:
        final body = RRect.fromLTRBR(10, 44, 292, 56, const Radius.circular(6));
        canvas.drawRRect(body, fill..color = _silver);
        canvas.drawRRect(body, stroke..color = _silverDark);
        canvas.drawOval(const Rect.fromLTRB(48, 38, 72, 48), fill..color = _silverDark);
        keys([120, 140, 160, 200, 220, 240], 50, Colors.white);
      case TunerShape.reed:
        canvas.drawPath(
          Path()
            ..moveTo(12, 46)
            ..lineTo(40, 44)
            ..lineTo(40, 56)
            ..lineTo(12, 54)
            ..close(),
          fill..color = const Color(0xFF1F1F1F),
        );
        canvas.drawRRect(RRect.fromLTRBR(40, 42, 70, 58, const Radius.circular(3)), fill..color = _black);
        canvas.drawRect(const Rect.fromLTRB(70, 44, 258, 56), fill..color = _black);
        canvas.drawPath(
          Path()
            ..moveTo(258, 44)
            ..lineTo(292, 30)
            ..lineTo(292, 70)
            ..lineTo(258, 56)
            ..close(),
          fill..color = _black,
        );
        keys([104, 124, 144, 184, 204, 224], 50, _silver);
      case TunerShape.saxophone:
        canvas.drawPath(
          Path()
            ..moveTo(52, 16)
            ..lineTo(112, 16)
            ..quadraticBezierTo(124, 16, 128, 28)
            ..lineTo(144, 68)
            ..quadraticBezierTo(154, 90, 186, 90)
            ..lineTo(222, 90)
            ..quadraticBezierTo(254, 90, 262, 60)
            ..lineTo(266, 42),
          stroke
            ..color = _brass
            ..strokeWidth = 15
            ..strokeCap = StrokeCap.round,
        );
        stroke.strokeWidth = 1.5;
        canvas.drawPath(
          Path()
            ..moveTo(254, 42)
            ..lineTo(280, 18)
            ..lineTo(294, 32)
            ..lineTo(276, 48)
            ..close(),
          fill..color = _brass,
        );
        canvas.drawPath(
          Path()
            ..moveTo(30, 12)
            ..lineTo(52, 13)
            ..lineTo(52, 19)
            ..lineTo(30, 20)
            ..close(),
          fill..color = const Color(0xFF1F1F1F),
        );
        keys([134, 146, 160, 176], 50, const Color(0xFFF3E3B9));
      case TunerShape.trumpet:
        final tube =
            Paint()
              ..color = _brass
              ..style = PaintingStyle.stroke
              ..strokeWidth = 7;
        canvas.drawLine(const Offset(24, 50), const Offset(206, 50), tube);
        canvas.drawPath(
          Path()
            ..moveTo(90, 50)
            ..lineTo(90, 76)
            ..quadraticBezierTo(90, 86, 100, 86)
            ..lineTo(170, 86)
            ..quadraticBezierTo(180, 86, 180, 76)
            ..lineTo(180, 50),
          tube..strokeWidth = 6,
        );
        canvas.drawPath(
          Path()
            ..moveTo(204, 46)
            ..lineTo(268, 30)
            ..quadraticBezierTo(292, 24, 296, 20)
            ..lineTo(296, 80)
            ..quadraticBezierTo(292, 76, 268, 70)
            ..lineTo(204, 54)
            ..close(),
          fill..color = _brass,
        );
        for (final x in [112.0, 128.0, 144.0]) {
          canvas.drawRRect(RRect.fromLTRBR(x, 30, x + 10, 74, const Radius.circular(2)), fill..color = _brassDark);
        }
        canvas.drawPath(
          Path()
            ..moveTo(12, 46)
            ..lineTo(24, 47)
            ..lineTo(24, 53)
            ..lineTo(12, 54)
            ..close(),
          fill..color = _brassDark,
        );
      case TunerShape.horn:
        final tube =
            Paint()
              ..color = _brass
              ..style = PaintingStyle.stroke
              ..strokeWidth = 6;
        canvas.drawCircle(const Offset(130, 50), 38, tube);
        canvas.drawCircle(const Offset(130, 50), 24, tube..strokeWidth = 4);
        canvas.drawLine(const Offset(54, 48), const Offset(94, 50), tube..strokeWidth = 5);
        canvas.drawPath(
          Path()
            ..moveTo(166, 60)
            ..lineTo(226, 70)
            ..quadraticBezierTo(258, 76, 266, 94)
            ..lineTo(266, 6)
            ..quadraticBezierTo(258, 24, 226, 30)
            ..lineTo(166, 40)
            ..close(),
          fill..color = _brass,
        );
      case TunerShape.trombone:
      case TunerShape.tuba:
        final tube =
            Paint()
              ..color = _brass
              ..style = PaintingStyle.stroke
              ..strokeWidth = shape == TunerShape.tuba ? 10 : 5;
        if (shape == TunerShape.trombone) {
          canvas.drawPath(
            Path()
              ..moveTo(16, 40)
              ..lineTo(250, 40)
              ..quadraticBezierTo(262, 40, 262, 52)
              ..quadraticBezierTo(262, 64, 250, 64)
              ..lineTo(120, 64),
            tube,
          );
          canvas.drawPath(
            Path()
              ..moveTo(120, 60)
              ..lineTo(40, 56)
              ..quadraticBezierTo(18, 54, 10, 44)
              ..lineTo(10, 84)
              ..quadraticBezierTo(18, 74, 40, 72)
              ..lineTo(120, 68)
              ..close(),
            fill..color = _brass,
          );
        } else {
          canvas.drawRRect(RRect.fromLTRBR(120, 30, 180, 92, const Radius.circular(24)), tube);
          canvas.drawPath(
            Path()
              ..moveTo(150, 34)
              ..lineTo(132, 6)
              ..lineTo(212, 6)
              ..lineTo(170, 34)
              ..close(),
            fill..color = _brass,
          );
          for (final x in [188.0, 202.0, 216.0]) {
            canvas.drawRRect(RRect.fromLTRBR(x, 46, x + 10, 78, const Radius.circular(2)), fill..color = _brassDark);
          }
        }
      case TunerShape.chromatic:
      case TunerShape.scroll:
      case TunerShape.headstock:
        // Tuning fork.
        final fork =
            Paint()
              ..color = _silverDark
              ..style = PaintingStyle.stroke
              ..strokeWidth = 6
              ..strokeCap = StrokeCap.round;
        canvas.drawPath(
          Path()
            ..moveTo(140, 10)
            ..lineTo(140, 50)
            ..quadraticBezierTo(140, 64, 150, 64)
            ..quadraticBezierTo(160, 64, 160, 50)
            ..lineTo(160, 10),
          fork,
        );
        canvas.drawLine(const Offset(150, 64), const Offset(150, 94), fork);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(WindInstrumentPainter old) => old.shape != shape;
}

/// Half-circle meter from -50 to +50 cent with a green zone around 0.
class TunerGaugePainter extends CustomPainter {
  TunerGaugePainter({
    required this.cents,
    required this.active,
    required this.track,
    required this.tick,
    required this.needle,
    required this.good,
  });

  /// Needle position; null hides it.
  final double? cents;
  final bool active;
  final Color track;
  final Color tick;
  final Color needle;
  final Color good;

  static const double _maxAngle = 55 * math.pi / 180;

  double _angle(double c) => c.clamp(-50, 50) / 50 * _maxAngle;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height - 10);
    final radius = math.min(size.width / 2 - 12, size.height - 20);
    final rect = Rect.fromCircle(center: center, radius: radius);
    final arc =
        Paint()
          ..color = track
          ..style = PaintingStyle.stroke
          ..strokeWidth = 14
          ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, -math.pi / 2 - _maxAngle - 0.1, 2 * _maxAngle + 0.2, false, arc);
    canvas.drawArc(
      rect,
      -math.pi / 2 - _angle(tunerInTuneCents),
      2 * _angle(tunerInTuneCents),
      false,
      arc
        ..color = good
        ..strokeCap = StrokeCap.butt,
    );
    final tickPaint =
        Paint()
          ..color = tick
          ..strokeWidth = 2;
    for (var c = -50; c <= 50; c += 10) {
      final a = _angle(c.toDouble()) - math.pi / 2;
      final outer = radius - 14;
      final inner = outer - (c % 50 == 0 ? 12 : 7);
      canvas.drawLine(
        center + Offset(math.cos(a), math.sin(a)) * inner,
        center + Offset(math.cos(a), math.sin(a)) * outer,
        tickPaint,
      );
    }
    final value = cents;
    if (value != null && active) {
      final a = _angle(value) - math.pi / 2;
      canvas.drawLine(
        center,
        center + Offset(math.cos(a), math.sin(a)) * (radius - 18),
        Paint()
          ..color = needle
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.drawCircle(center, 7, Paint()..color = active && value != null ? needle : tick);
  }

  @override
  bool shouldRepaint(TunerGaugePainter old) =>
      old.cents != cents || old.active != active || old.needle != needle || old.track != track;
}
