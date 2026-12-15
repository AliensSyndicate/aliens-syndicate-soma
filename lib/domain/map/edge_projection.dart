import 'dart:math' as math;

class EdgePlacement {
  const EdgePlacement({required this.x, required this.y, required this.angle, required this.outside});

  final double x;
  final double y;

  /// Direção em radianos a partir do centro da área visível (0 = direita, pi / 2 = baixo).
  final double angle;

  /// Progresso normalizado (0..1) na faixa de transição além da borda (0 = pino inteiro, 1 = apenas bolha).
  final double outside;
}

/// O cross-fade entre pino e bolha depende apenas da posição (sem timers)
/// para acompanhar o arraste sem estados intermediários.
abstract final class EdgeProjection {
  /// Distância em pixels além da borda para a transição entre pino e bolha.
  static const double transitionBand = 56;

  /// [halfSize] é metade do indicador/pino mantido dentro da área visível;
  /// retorna null se o pino já couber dentro dela.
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

  /// Apaga antes da bolha completar (0..0.7) para evitar sobreposição total.
  static double pinOpacity(double outside) => 1 - _smooth(0, 0.7, outside);

  /// Começa a aparecer quando o pino já está sumindo (0.3..1).
  static double bubbleOpacity(double outside) => _smooth(0.3, 1, outside);
}
