import 'dart:math' as math;

/// Where an indicator for an off-screen pin sits on the border of the visible
/// area, and which way the pin lies from there.
class EdgePlacement {
  const EdgePlacement({required this.x, required this.y, required this.angle, required this.outside});

  /// Centre of the indicator, in the same coordinates as the input.
  final double x;
  final double y;

  /// Direction from the middle of the visible area to the pin, in radians
  /// (0 = right, pi / 2 = down).
  final double angle;

  /// How far the pin is past the point where it stops fitting, 0..1 over the
  /// transition band: 0 = the pin is whole, 1 = only the bubble is shown.
  final double outside;
}

/// Pure geometry for the off-screen pin indicators: a pin whose body would not
/// fit inside the visible area is drawn on the border, on the line from the
/// middle of the area to the pin, so its position tells where to look.
///
/// The pin and its bubble cross-fade as a function of position only (no
/// timers), so the swap follows the finger while panning and is never
/// half-done: see [pinOpacity] and [bubbleOpacity].
abstract final class EdgeProjection {
  /// Pixels past the border over which the pin hands over to the bubble.
  static const double transitionBand = 56;

  /// [targetX]/[targetY] is the centre of the pin body on screen. The visible
  /// area is [left]..[right] x [top]..[bottom]; [halfSize] is half of the
  /// indicator (and of the pin body), kept inside the area.
  ///
  /// Returns null when the pin body fits inside the area (no indicator).
  static EdgePlacement? place({
    required double targetX,
    required double targetY,
    required double left,
    required double top,
    required double right,
    required double bottom,
    required double halfSize,
  }) {
    final double cx = (left + right) / 2;
    final double cy = (top + bottom) / 2;
    final double halfWidth = (right - left) / 2 - halfSize;
    final double halfHeight = (bottom - top) / 2 - halfSize;
    if (halfWidth <= 0 || halfHeight <= 0) return null;
    final double dx = targetX - cx;
    final double dy = targetY - cy;
    final double pastX = math.max(0, dx.abs() - halfWidth);
    final double pastY = math.max(0, dy.abs() - halfHeight);
    if (pastX == 0 && pastY == 0) return null;
    final double tx = dx == 0 ? double.infinity : halfWidth / dx.abs();
    final double ty = dy == 0 ? double.infinity : halfHeight / dy.abs();
    final double t = math.min(tx, ty);
    return EdgePlacement(
      x: cx + dx * t,
      y: cy + dy * t,
      angle: math.atan2(dy, dx),
      outside: (math.sqrt(pastX * pastX + pastY * pastY) / transitionBand).clamp(0, 1).toDouble(),
    );
  }

  static double _smooth(double from, double to, double v) {
    final double t = ((v - from) / (to - from)).clamp(0, 1).toDouble();
    return t * t * (3 - 2 * t);
  }

  /// Opacity of the pin itself: whole at 0, gone before the bubble is whole.
  static double pinOpacity(double outside) => 1 - _smooth(0, 0.7, outside);

  /// Opacity of the bubble: starts when the pin is already fading.
  static double bubbleOpacity(double outside) => _smooth(0.3, 1, outside);
}
