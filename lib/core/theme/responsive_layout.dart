import 'dart:math' as math;

/// Shared presentation constraints; no game rules depend on screen size.
abstract final class ResponsiveLayout {
  static const double contentMaxWidth = 520;
  static const double boardMaxSize = 640;

  /// Preserve the existing width ratio, allowing room for the HUDs and dice.
  static double boardSize({required double width, required double height}) {
    return math.max(
      0.0,
      math.min(boardMaxSize, math.min(width * 0.985, height / 1.44)),
    );
  }
}
