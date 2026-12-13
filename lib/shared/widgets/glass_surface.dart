import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';

/// Frosted glass panel: a translucent tint over a background blur, with a
/// light sheen. With [blur] it also blurs what is behind it (map, lists). Use
/// blur only for floating panels; it is costly inside long scrolling lists.
/// Present below every [GlassSurface]. Lists drawn on glass leave out the
/// divider lines between items.
class GlassScope extends InheritedWidget {
  const GlassScope({super.key, required super.child});

  static bool of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<GlassScope>() != null;

  @override
  bool updateShouldNotify(GlassScope oldWidget) => false;
}

class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = Radii.card,
    this.blur = true,
    this.color,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final bool blur;

  /// Tint of the glass. Defaults to [Glass.tint]; pass a denser or coloured
  /// tint for emphasis. The sheen is always applied on top.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final Widget panel = DecoratedBox(
      decoration: BoxDecoration(
        color: color ?? Glass.tint,
        borderRadius: borderRadius,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: Glass.fill,
          borderRadius: borderRadius,
        ),
        child: GlassScope(child: child),
      ),
    );
    return ClipRRect(
      borderRadius: borderRadius,
      child: blur
          ? BackdropFilter(
              filter: ImageFilter.blur(sigmaX: Glass.blur, sigmaY: Glass.blur),
              child: panel,
            )
          : panel,
    );
  }
}
