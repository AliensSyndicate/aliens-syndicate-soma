import 'dart:math' as math;

import 'package:bruci/domain/map/edge_projection.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  EdgePlacement? at(double x, double y) => EdgeProjection.place(
        targetX: x,
        targetY: y,
        left: 0,
        top: 100,
        right: 400,
        bottom: 700,
        halfSize: 32,
      );

  test('a pin that fits inside the visible area has no indicator', () {
    expect(at(200, 400), isNull);
    expect(at(40, 140), isNull);
  });

  test('a pin to the right lands on the right border, same height', () {
    final EdgePlacement p = at(900, 400)!;
    expect(p.x, closeTo(400 - 32, 1e-9));
    expect(p.y, closeTo(400, 1e-9));
    expect(p.angle, closeTo(0, 1e-9));
  });

  test('a pin above lands on the top border and the arrow points up', () {
    final EdgePlacement p = at(200, -500)!;
    expect(p.y, closeTo(100 + 32, 1e-9));
    expect(p.x, closeTo(200, 1e-9));
    expect(p.angle, closeTo(-math.pi / 2, 1e-9));
  });

  test('a diagonal pin sits on the border along the line to it', () {
    final EdgePlacement p = at(1200, 1500)!;
    // The area is wider in pixels than tall relative to the line, so the line
    // reaches the right border first.
    expect(p.x, closeTo(400 - 32, 1e-9));
    expect(p.y, lessThanOrEqualTo(700 - 32));
    final double slope = (1500 - 400) / (1200 - 200);
    expect((p.y - 400) / (p.x - 200), closeTo(slope, 1e-9));
  });

  test('a visible area too small for the indicator gives nothing', () {
    expect(
      EdgeProjection.place(targetX: 500, targetY: 500, left: 0, top: 0, right: 50, bottom: 50, halfSize: 32),
      isNull,
    );
  });

  group('hand-over between the pin and its bubble', () {
    test('just past the border the pin still shows and the bubble is not there yet', () {
      final EdgePlacement p = at(200 + 168 + 1, 400)!;
      expect(EdgeProjection.pinOpacity(p.outside), greaterThan(0.95));
      expect(EdgeProjection.bubbleOpacity(p.outside), 0);
    });

    test('well past the border only the bubble shows', () {
      final EdgePlacement p = at(900, 400)!;
      expect(p.outside, 1);
      expect(EdgeProjection.pinOpacity(p.outside), 0);
      expect(EdgeProjection.bubbleOpacity(p.outside), 1);
    });

    test('the pin only fades out and the bubble only fades in as the pin moves away', () {
      double lastPin = 1;
      double lastBubble = 0;
      for (double x = 200 + 168; x <= 200 + 168 + 80; x += 2) {
        final EdgePlacement? p = at(x, 400);
        final double pin = p == null ? 1 : EdgeProjection.pinOpacity(p.outside);
        final double bubble = p == null ? 0 : EdgeProjection.bubbleOpacity(p.outside);
        expect(pin, lessThanOrEqualTo(lastPin + 1e-9));
        expect(bubble, greaterThanOrEqualTo(lastBubble - 1e-9));
        lastPin = pin;
        lastBubble = bubble;
      }
    });

    test('the pin is gone before the bubble is whole, with only a short overlap', () {
      for (double o = 0; o <= 1; o += 0.01) {
        expect(EdgeProjection.pinOpacity(o) + EdgeProjection.bubbleOpacity(o), lessThanOrEqualTo(1.25));
      }
    });
  });
}
