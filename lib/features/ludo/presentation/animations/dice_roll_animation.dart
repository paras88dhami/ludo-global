import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Presentation-only trajectory. The game engine supplies the landing face.
@immutable
class DiceRollFrame {
  const DiceRollFrame({
    required this.x,
    required this.y,
    required this.z,
    this.lift = 0,
    this.horizontal = 0,
  });

  final double x;
  final double y;
  final double z;
  final double lift;
  final double horizontal;

  factory DiceRollFrame.rest(int value) {
    switch (value) {
      case 2:
        return const DiceRollFrame(x: -math.pi / 2, y: 0, z: 0);
      case 3:
        return const DiceRollFrame(x: 0, y: -math.pi / 2, z: 0);
      case 4:
        return const DiceRollFrame(x: 0, y: math.pi / 2, z: 0);
      case 5:
        return const DiceRollFrame(x: math.pi / 2, y: 0, z: 0);
      case 6:
        return const DiceRollFrame(x: 0, y: math.pi, z: 0);
      default:
        return const DiceRollFrame(x: 0, y: 0, z: 0);
    }
  }
}

abstract final class DiceRollAnimation {
  // Keep the result visible before the screen releases the turn.
  static const Duration duration = Duration(milliseconds: 900);
  static const Duration visualDuration = Duration(milliseconds: 800);

  static DiceRollFrame frame({
    required int from,
    required int to,
    required double progress,
    required Offset launchDirection,
  }) {
    final double t = progress.clamp(0.0, 1.0).toDouble();
    final DiceRollFrame start = DiceRollFrame.rest(from);
    final DiceRollFrame end = DiceRollFrame.rest(to);
    if (t == 0) {
      return start;
    }
    if (t == 1) {
      return end;
    }

    double direction = 1;
    if (launchDirection.dx < 0) {
      direction = -1;
    }
    final double rotation = Curves.easeOutCubic.transform(t);
    final double lift;
    if (t < 0.48) {
      lift = _arc(t / 0.48) * 0.28;
    } else if (t < 0.75) {
      lift = _arc((t - 0.48) / 0.27) * 0.095;
    } else if (t < 0.90) {
      lift = _arc((t - 0.75) / 0.15) * 0.027;
    } else {
      lift = 0;
    }

    return DiceRollFrame(
      x: start.x + (end.x + 4 * math.pi - start.x) * rotation,
      y: start.y + (end.y + direction * 2 * math.pi - start.y) * rotation,
      z: direction * 2 * math.pi * rotation,
      lift: lift,
      horizontal: direction * 0.08 * math.sin(math.pi * t),
    );
  }

  static double _arc(double t) => 4 * t * (1 - t);
}
