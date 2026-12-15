import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';

/// Sinaliza descendentes sobre fundo de vidro (listas omitem divisórias dentro de [GlassScope]).
class GlassScope extends InheritedWidget {
  const GlassScope({super.key, required super.child});

  static bool of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<GlassScope>() != null;

  @override
  bool updateShouldNotify(GlassScope oldWidget) => false;
}

/// Painel de vidro fosco; evite `blur: true` em listas longas pelo custo de renderização.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = Radii.card,
    this.blur = true,
    this.blurSigma = Glass.blur,
    this.color,
    this.gradient,
    this.shape,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final bool blur;
  final double blurSigma;

  final Color? color;
  final Gradient? gradient;

  final ShapeBorder? shape;

  @override
  Widget build(BuildContext context) {
    final ShapeBorder? outline = shape;
    if (outline != null) {
      final Widget panel = DecoratedBox(
        decoration: ShapeDecoration(color: color ?? Glass.tint, shape: outline),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            gradient: gradient ?? Glass.fill,
            shape: outline,
          ),
          child: GlassScope(child: child),
        ),
      );
      return ClipPath(
        clipper: ShapeBorderClipper(shape: outline),
        child: blur
            ? BackdropFilter(
                filter: ImageFilter.blur(
                  sigmaX: blurSigma,
                  sigmaY: blurSigma,
                ),
                child: panel,
              )
            : panel,
      );
    }
    final Widget panel = DecoratedBox(
      decoration: BoxDecoration(
        color: color ?? Glass.tint,
        borderRadius: borderRadius,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: gradient ?? Glass.fill,
          borderRadius: borderRadius,
        ),
        child: GlassScope(child: child),
      ),
    );
    return ClipRRect(
      borderRadius: borderRadius,
      child: blur
          ? BackdropFilter(
              filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
              child: panel,
            )
          : panel,
    );
  }
}
