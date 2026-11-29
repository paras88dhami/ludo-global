import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../animations/dice_roll_animation.dart';

/// Projects a solid six-faced cube onto a Flutter canvas. No image swapping,
/// platform views, external assets, or physics dependencies are required.
class DiceCubePainter extends CustomPainter {
  const DiceCubePainter({
    required this.frame,
    required this.animation,
  }) : super(repaint: animation);

  final DiceRollFrame Function() frame;
  final Animation<double> animation;

  static const List<_Face> _faces = <_Face>[
    _Face(1, _Vector(0, 0, 1), _Vector(1, 0, 0), _Vector(0, 1, 0)),
    _Face(6, _Vector(0, 0, -1), _Vector(-1, 0, 0), _Vector(0, 1, 0)),
    _Face(3, _Vector(1, 0, 0), _Vector(0, 0, -1), _Vector(0, 1, 0)),
    _Face(4, _Vector(-1, 0, 0), _Vector(0, 0, 1), _Vector(0, 1, 0)),
    _Face(2, _Vector(0, -1, 0), _Vector(1, 0, 0), _Vector(0, 0, 1)),
    _Face(5, _Vector(0, 1, 0), _Vector(1, 0, 0), _Vector(0, 0, -1)),
  ];

  static const List<List<Offset>> _pips = <List<Offset>>[
    <Offset>[Offset.zero],
    <Offset>[Offset(-0.48, -0.48), Offset(0.48, 0.48)],
    <Offset>[Offset(-0.48, -0.48), Offset.zero, Offset(0.48, 0.48)],
    <Offset>[
      Offset(-0.48, -0.48), Offset(0.48, -0.48),
      Offset(-0.48, 0.48), Offset(0.48, 0.48),
    ],
    <Offset>[
      Offset(-0.48, -0.48), Offset(0.48, -0.48), Offset.zero,
      Offset(-0.48, 0.48), Offset(0.48, 0.48),
    ],
    <Offset>[
      Offset(-0.48, -0.48), Offset(0.48, -0.48),
      Offset(-0.48, 0), Offset(0.48, 0),
      Offset(-0.48, 0.48), Offset(0.48, 0.48),
    ],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }
    final DiceRollFrame pose = frame();
    final double extent = size.shortestSide;
    final double half = extent * 0.315;
    final double camera = 7 * half;
    final Offset center = Offset(
      size.width / 2 + pose.horizontal * extent,
      size.height / 2 - pose.lift * extent,
    );

    // The shadow stays on the ground while the cube lifts and rotates.
    final double shadowScale = 1 - pose.lift * 1.1;
    final Rect shadow = Rect.fromCenter(
      center: Offset(center.dx, size.height / 2 + half * 1.13),
      width: half * 1.9 * shadowScale,
      height: half * 0.30 * shadowScale,
    );
    canvas.drawOval(
      shadow,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.28 - pose.lift * 0.45)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, extent * 0.045),
    );

    // Rotate the entire cube, then apply a small fixed camera tilt.
    _Vector rotate(_Vector point) => point
        .rotateX(pose.x)
        .rotateY(pose.y)
        .rotateZ(pose.z)
        .rotateX(-0.13)
        .rotateY(0.16);

    Offset project(_Vector point) {
      final _Vector rotated = rotate(point);
      final double perspective = camera / (camera - rotated.z * half);
      return center + Offset(rotated.x, rotated.y) * half * perspective;
    }

    final List<_Face> visible = _faces.where((_Face face) {
      final _Vector normal = rotate(face.normal);
      // Camera is at (0, 0, 7) in cube units.
      return normal.z * 7 > 1;
    }).toList()
      ..sort((_Face a, _Face b) =>
          rotate(a.normal).z.compareTo(rotate(b.normal).z));

    for (final _Face face in visible) {
      final _Vector normal = rotate(face.normal);
      final double light = (0.62 + 0.26 * normal.z -
              0.15 * normal.y - 0.10 * normal.x)
          .clamp(0.35, 1.0)
          .toDouble();
      final List<Offset> corners = <Offset>[
        project(face.point(-1, -1)),
        project(face.point(1, -1)),
        project(face.point(1, 1)),
        project(face.point(-1, 1)),
      ];
      final Path shell = Path()..addPolygon(corners, true);
      final Rect bounds = shell.getBounds();
      if (bounds.isEmpty) {
        continue;
      }

      canvas.drawPath(
        shell,
        Paint()
          ..color = Color.lerp(
            const Color(0xFF778398),
            const Color(0xFFEBEDF4),
            light,
          )!,
      );
      final List<Offset> inset = <Offset>[
        project(face.point(-0.94, -0.94)),
        project(face.point(0.94, -0.94)),
        project(face.point(0.94, 0.94)),
        project(face.point(-0.94, 0.94)),
      ];
      final Path surface = _roundedPolygon(inset);
      canvas.drawPath(
        surface,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              Color.lerp(const Color(0xFF8995A8), Colors.white, light)!,
              Color.lerp(const Color(0xFF69768A), const Color(0xFFD9DFE9), light)!,
            ],
          ).createShader(bounds),
      );

      for (final Offset pip in _pips[face.value - 1]) {
        final Path dot = Path();
        for (int index = 0; index < 16; index++) {
          final double angle = index * math.pi / 8;
          final Offset point = project(face.point(
            pip.dx + 0.155 * math.cos(angle),
            pip.dy + 0.155 * math.sin(angle),
          ));
          if (index == 0) {
            dot.moveTo(point.dx, point.dy);
          } else {
            dot.lineTo(point.dx, point.dy);
          }
        }
        dot.close();
        canvas.drawPath(dot, Paint()..color = const Color(0xFF0B172C));
      }
    }
  }

  Path _roundedPolygon(List<Offset> corners) {
    final Path path = Path();
    for (int index = 0; index < corners.length; index++) {
      final Offset corner = corners[index];
      final Offset previous = corners[(index + 3) % 4];
      final Offset next = corners[(index + 1) % 4];
      final Offset start = Offset.lerp(corner, previous, 0.12)!;
      final Offset end = Offset.lerp(corner, next, 0.12)!;
      if (index == 0) {
        path.moveTo(start.dx, start.dy);
      } else {
        path.lineTo(start.dx, start.dy);
      }
      path.quadraticBezierTo(corner.dx, corner.dy, end.dx, end.dy);
    }
    return path..close();
  }

  @override
  bool shouldRepaint(covariant DiceCubePainter oldDelegate) => true;
}

@immutable
class _Face {
  const _Face(this.value, this.normal, this.right, this.down);

  final int value;
  final _Vector normal;
  final _Vector right;
  final _Vector down;

  _Vector point(double u, double v) => _Vector(
        normal.x + right.x * u + down.x * v,
        normal.y + right.y * u + down.y * v,
        normal.z + right.z * u + down.z * v,
      );
}

@immutable
class _Vector {
  const _Vector(this.x, this.y, this.z);

  final double x;
  final double y;
  final double z;

  _Vector rotateX(double a) => _Vector(
        x,
        y * math.cos(a) - z * math.sin(a),
        y * math.sin(a) + z * math.cos(a),
      );

  _Vector rotateY(double a) => _Vector(
        x * math.cos(a) + z * math.sin(a),
        y,
        -x * math.sin(a) + z * math.cos(a),
      );

  _Vector rotateZ(double a) => _Vector(
        x * math.cos(a) - y * math.sin(a),
        x * math.sin(a) + y * math.cos(a),
        z,
      );
}
