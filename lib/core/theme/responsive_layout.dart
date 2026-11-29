import 'dart:math' as math;

/// Shared presentation constraints; no game rules depend on screen size.
abstract final class ResponsiveLayout {
  static const double contentMaxWidth = 520;
  static const double boardMaxSize = 640;

  static const double landscapeRailMinWidth = 128;
  static const double landscapeRailMaxControlWidth = 210;

  static bool supportsLandscape({
    required double width,
    required double height,
  }) {
    return width > height && width >= 480 && height >= 220;
  }

  /// Keep both side rails usable while dedicating the height to a square board.
  static double landscapeBoardSize({
    required double width,
    required double height,
  }) {
    return math.max(
      0.0,
      math.min(
        boardMaxSize,
        math.min(
          height - 8,
          math.min(width - 2 * landscapeRailMinWidth, width / 1.72),
        ),
      ),
    );
  }

  /// Reserve the player row and space for the rolling die at either end.
  static double landscapeHudInset(double boardSize) => boardSize / 15 * 3.8;

  /// Preserve the existing width ratio, allowing room for the HUDs and dice.
  static double boardSize({required double width, required double height}) {
    return math.max(
      0.0,
      math.min(boardMaxSize, math.min(width * 0.985, height / 1.44)),
    );
  }
}
