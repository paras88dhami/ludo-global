import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/entities/power_type.dart';

class PowerIcon extends StatelessWidget {
  const PowerIcon({required this.type, required this.size, super.key});

  final PowerType type;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _PowerIconPainter(type)),
    );
  }
}

class _PowerIconPainter extends CustomPainter {
  const _PowerIconPainter(this.type);

  final PowerType type;

  @override
  void paint(Canvas canvas, Size size) {
    final double diameter = math.min(size.width, size.height);
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(diameter / 60);
    final Color color = switch (type) {
      PowerType.shield => const Color(0xFF1976D2),
      PowerType.diceControl => const Color(0xFF7541C5),
      PowerType.doubleDistance => const Color(0xFFDC4149),
      PowerType.bonusRoll => const Color(0xFFD99A00),
    };
    canvas.drawCircle(Offset.zero, 30, Paint()..color = color);
    switch (type) {
      case PowerType.shield:
        final Path shield = Path()
          ..moveTo(0, -19)
          ..lineTo(16, -12)
          ..lineTo(16, 1)
          ..quadraticBezierTo(16, 13, 0, 20)
          ..quadraticBezierTo(-16, 13, -16, 1)
          ..lineTo(-16, -12)
          ..close();
        canvas.drawPath(shield, Paint()..color = Colors.white);
        final Path check = Path()
          ..moveTo(-8, 0)
          ..lineTo(-2, 6)
          ..lineTo(9, -7);
        canvas.drawPath(
          check,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.5
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
        break;
      case PowerType.diceControl:
        _drawDie(canvas, color, const Offset(0, 8), 0, 30, true);
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(0, -7), width: 20, height: 8),
          Paint()..color = const Color(0xFF482180),
        );
        canvas.drawLine(
          const Offset(0, -7),
          const Offset(6, -20),
          Paint()
            ..color = Colors.white
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(
          const Offset(6, -21),
          7,
          Paint()..color = const Color(0xFFFFD166),
        );
        break;
      case PowerType.doubleDistance:
        _drawDie(canvas, color, const Offset(-9, -8), -math.pi / 12, 27, false);
        _drawDie(canvas, color, const Offset(9, 8), math.pi / 12, 27, false);
        break;
      case PowerType.bonusRoll:
        final TextPainter text = TextPainter(
          text: const TextSpan(
            text: '+1',
            style: TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w800,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
        text.dispose();
        break;
    }
    canvas.restore();
  }

  void _drawDie(
    Canvas canvas,
    Color color,
    Offset center,
    double angle,
    double side,
    bool five,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final RRect face = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: side, height: side),
      const Radius.circular(5),
    );
    canvas.drawRRect(face, Paint()..color = Colors.white);
    canvas.drawRRect(
      face,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    final double offset = side * 0.26;
    final List<Offset> pips = <Offset>[
      Offset(-offset, -offset),
      Offset.zero,
      Offset(offset, offset),
      if (five) Offset(-offset, offset),
      if (five) Offset(offset, -offset),
    ];
    for (final Offset pip in pips) {
      canvas.drawCircle(pip, side * 0.095, Paint()..color = color);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PowerIconPainter oldDelegate) {
    return oldDelegate.type != type;
  }
}
