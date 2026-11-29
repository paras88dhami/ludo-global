import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../animations/dice_roll_animation.dart';

/// Renders a single rounded solid die with smooth normals across its bevels.
class DiceCubePainter extends CustomPainter {
  const DiceCubePainter({
    required this.frame,
    required this.animation,
  }) : super(repaint: animation);

  final DiceRollFrame Function() frame;
  final Animation<double> animation;

  // The cube spans -1 to 1. A radius of 0.28 is 14% of its full width.
  static const double _cornerRadius = 0.28;
  static const double _core = 1 - _cornerRadius;
  static const double _rollingCameraTilt = -0.28;
  static const double _cameraTransition = 0.10;
  static const double _cameraDistance = 7;
  static const List<double> _grid = <double>[
    -1, -0.93, -0.86, -0.79, -_core,
    _core, 0.79, 0.86, 0.93, 1,
  ];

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

  // Object-space geometry is generated once, not on every animation frame.
  static final _Mesh _mesh = _buildMesh();
  static final Rect _restBounds = _projectedBounds(
    _mesh.vertices.map((_MeshVertex vertex) {
      return _projectUnit(vertex.position);
    }),
  );
  static final Rect _rollingBounds = _projectedBounds(
    _mesh.vertices.map((_MeshVertex vertex) {
      return _projectUnit(vertex.position.rotateX(_rollingCameraTilt));
    }),
  );
  static final _Vector _light = const _Vector(-0.40, -0.52, 0.75).unit();
  static final _Vector _halfLight =
      const _Vector(-0.40, -0.52, 1.75).unit();

  static _Mesh _buildMesh() {
    final List<_MeshVertex> vertices = <_MeshVertex>[];
    final List<int> triangles = <int>[];
    final int stride = _grid.length;
    for (final _Face face in _faces) {
      final int base = vertices.length;
      for (final double v in _grid) {
        for (final double u in _grid) {
          final _Vector point = face.point(u, v);
          final _Vector core = _Vector(
            point.x.clamp(-_core, _core).toDouble(),
            point.y.clamp(-_core, _core).toDouble(),
            point.z.clamp(-_core, _core).toDouble(),
          );
          final _Vector normal = (point - core).unit();
          vertices.add(_MeshVertex(
            position: core + normal * _cornerRadius,
            normal: normal,
          ));
        }
      }
      for (int row = 0; row < stride - 1; row++) {
        for (int column = 0; column < stride - 1; column++) {
          final int a = base + row * stride + column;
          final int b = a + 1;
          final int c = a + stride;
          final int d = c + 1;
          triangles.addAll(<int>[a, b, d, a, d, c]);
        }
      }
    }
    return _Mesh(vertices: vertices, triangles: triangles);
  }

  static Offset _projectUnit(_Vector point) {
    final double perspective = _cameraDistance / (_cameraDistance - point.z);
    return Offset(point.x, point.y) * perspective;
  }

  static Rect _projectedBounds(Iterable<Offset> points) {
    double left = double.infinity;
    double top = double.infinity;
    double right = double.negativeInfinity;
    double bottom = double.negativeInfinity;
    for (final Offset point in points) {
      left = math.min(left, point.dx);
      top = math.min(top, point.dy);
      right = math.max(right, point.dx);
      bottom = math.max(bottom, point.dy);
    }
    return Rect.fromLTRB(left, top, right, bottom);
  }

  // Keep the existing rolling camera between the short launch and
  // landing transitions. Both endpoints use a straight, front-facing view.
  static double _cameraBlend(double progress) {
    final double distance = math.min(progress, 1 - progress);
    final double t = (distance / _cameraTransition).clamp(0.0, 1.0).toDouble();
    return t * t * (3 - 2 * t);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }
    final DiceRollFrame pose = frame();
    final double extent = size.shortestSide;
    final double half = extent * 0.315;
    final double centerX = size.width / 2 + pose.horizontal * extent;
    final double cameraBlend = _cameraBlend(animation.value);
    final double cameraTilt = _rollingCameraTilt * cameraBlend;
    // Blend the baseline together with the camera so the resting die is
    // centered and the original rolling ground contact is preserved.
    final double referenceHeight = _restBounds.height +
        (_rollingBounds.height - _restBounds.height) * cameraBlend;
    final double groundY = size.height / 2 + referenceHeight * half / 2;

    // Rotate the basis once. Every point and normal then uses the same
    // transform, including the pips and the curved corner geometry.
    _Vector rotateBasis(_Vector point) => point
        .rotateX(pose.x)
        .rotateY(pose.y)
        .rotateZ(pose.z)
        .rotateX(cameraTilt);

    final _Vector axisX = rotateBasis(const _Vector(1, 0, 0));
    final _Vector axisY = rotateBasis(const _Vector(0, 1, 0));
    final _Vector axisZ = rotateBasis(const _Vector(0, 0, 1));

    _Vector rotate(_Vector point) =>
        axisX * point.x + axisY * point.y + axisZ * point.z;

    final List<Offset> projected = <Offset>[];
    final List<Color> colors = <Color>[];
    for (final _MeshVertex vertex in _mesh.vertices) {
      projected.add(_projectUnit(rotate(vertex.position)) * half);
      colors.add(_resinColor(rotate(vertex.normal)));
    }

    // Anchor the projected silhouette, not the cube's mathematical origin.
    // During a tumble, the lowest point follows the existing bounce lift.
    final Rect bounds = _projectedBounds(projected);
    final Offset origin = Offset(
      centerX - bounds.center.dx,
      groundY - pose.lift * extent - bounds.bottom,
    );
    final List<Offset> positions = projected
        .map((Offset point) => point + origin)
        .toList(growable: false);

    Offset project(_Vector point) =>
        origin + _projectUnit(rotate(point)) * half;

    _paintShadow(canvas, size, pose, half, centerX, groundY);

    // The rounded cube is convex. Cull back-facing triangles, so no hidden
    // surface is painted through the body during a tumble.
    final List<int> visible = <int>[];
    for (int i = 0; i < _mesh.triangles.length; i += 3) {
      final int a = _mesh.triangles[i];
      final int b = _mesh.triangles[i + 1];
      final int c = _mesh.triangles[i + 2];
      final Offset ab = positions[b] - positions[a];
      final Offset ac = positions[c] - positions[a];
      if (ab.dx * ac.dy - ab.dy * ac.dx > 0) {
        visible.addAll(<int>[a, b, c]);
      }
    }

    // One mesh draw with interpolated vertex colors avoids dark face borders
    // and keeps the material continuous across the rounded silhouette.
    canvas.drawVertices(
      ui.Vertices(
        ui.VertexMode.triangles,
        positions,
        colors: colors,
        indices: visible,
      ),
      BlendMode.modulate,
      Paint()..color = Colors.white,
    );

    for (final _Face face in _faces) {
      if (rotate(face.normal).z * _cameraDistance <= 1) {
        continue;
      }
      for (final Offset pip in _pips[face.value - 1]) {
        _paintPip(canvas, face, pip, project);
      }
    }
  }

  Color _resinColor(_Vector normal) {
    final double diffuse = math.max(0.0, normal.dot(_light));
    final double specular = math.pow(
      math.max(0.0, normal.dot(_halfLight)),
      20,
    ).toDouble();
    final double brightness =
        (0.14 + 0.76 * diffuse + 0.10 * specular).clamp(0.0, 1.0).toDouble();
    return Color.lerp(
      const Color(0xFFB0B4B8),
      const Color(0xFFFFFDF7),
      brightness,
    )!;
  }

  void _paintShadow(
    Canvas canvas,
    Size size,
    DiceRollFrame pose,
    double half,
    double centerX,
    double groundY,
  ) {
    final double shadowScale = 1 - pose.lift * 1.1;
    final Rect shadow = Rect.fromCenter(
      center: Offset(centerX, groundY),
      width: half * 1.9 * shadowScale,
      height: half * 0.30 * shadowScale,
    );
    canvas.drawOval(
      shadow,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.25 - pose.lift * 0.40)
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          size.shortestSide * (0.035 + pose.lift * 0.045),
        ),
    );
  }

  void _paintPip(
    Canvas canvas,
    _Face face,
    Offset pip,
    Offset Function(_Vector) project,
  ) {
    final Path rim = _pipPath(face, pip, 0.158, project);
    final Rect bounds = rim.getBounds();
    if (bounds.isEmpty) {
      return;
    }

    // Dark upper lip and a subtle lower highlight suggest an inset, rather
    // than a shiny sticker. The pip remains anchored to the flat face.
    canvas.drawPath(
      rim,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF777975), Color(0xFFECEAE4)],
        ).createShader(bounds),
    );

    final Path inset = _pipPath(face, pip, 0.137, project);
    final Rect insetBounds = inset.getBounds();
    if (insetBounds.isEmpty) {
      return;
    }
    canvas.drawPath(
      inset,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF141719), Color(0xFF303336)],
        ).createShader(insetBounds),
    );
  }

  Path _pipPath(
    _Face face,
    Offset pip,
    double radius,
    Offset Function(_Vector) project,
  ) {
    final List<Offset> points = <Offset>[];
    for (int index = 0; index < 24; index++) {
      final double angle = index * math.pi / 12;
      points.add(project(face.point(
        pip.dx + radius * math.cos(angle),
        pip.dy + radius * math.sin(angle),
      )));
    }
    return Path()..addPolygon(points, true);
  }

  @override
  bool shouldRepaint(covariant DiceCubePainter oldDelegate) => true;
}

@immutable
class _Mesh {
  const _Mesh({required this.vertices, required this.triangles});

  final List<_MeshVertex> vertices;
  final List<int> triangles;
}

@immutable
class _MeshVertex {
  const _MeshVertex({required this.position, required this.normal});

  final _Vector position;
  final _Vector normal;
}

@immutable
class _Face {
  const _Face(this.value, this.normal, this.right, this.down);

  final int value;
  final _Vector normal;
  final _Vector right;
  final _Vector down;

  _Vector point(double u, double v) => normal + right * u + down * v;
}

@immutable
class _Vector {
  const _Vector(this.x, this.y, this.z);

  final double x;
  final double y;
  final double z;

  _Vector operator +(_Vector other) =>
      _Vector(x + other.x, y + other.y, z + other.z);

  _Vector operator -(_Vector other) =>
      _Vector(x - other.x, y - other.y, z - other.z);

  _Vector operator *(double factor) =>
      _Vector(x * factor, y * factor, z * factor);

  double dot(_Vector other) => x * other.x + y * other.y + z * other.z;

  _Vector unit() => this * (1 / math.sqrt(dot(this)));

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
