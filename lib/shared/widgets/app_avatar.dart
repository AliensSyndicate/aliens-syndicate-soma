import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';

class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    required this.seed,
    required this.initials,
    this.photoUrl,
    this.size = Sizes.avatarMd,
    this.ringColor,
    this.ringWidth = BorderWidths.markerRing,
    this.dimmed = false,
    this.cornerRadius,
  });

  final String seed;
  final String initials;
  final String? photoUrl;
  final double size;
  final Color? ringColor;
  final double ringWidth;
  final bool dimmed;

  final double? cornerRadius;

  /// Raio proporcional ao formato de superelipse do pin de localização.
  static double radiusFor(double size) =>
      size * (Radii.marker / Sizes.markerBody);

  static ShapeBorder shapeFor(double size, {double? cornerRadius}) =>
      RoundedSuperellipseBorder(
        borderRadius: BorderRadius.circular(cornerRadius ?? radiusFor(size)),
      );

  static Color colorFor(String seed) {
    final int hash = seed.codeUnits.fold<int>(
      0,
      (int a, int b) => (a * 31 + b) & 0x7fffffff,
    );
    return AppColors.avatarPalette[hash % AppColors.avatarPalette.length];
  }

  bool get _hasNetworkPhoto => photoUrl != null && photoUrl!.startsWith('http');

  @override
  Widget build(BuildContext context) {
    final Widget fallback = Center(
      child: Text(
        initials,
        style: TextStyles.bodyStrong.copyWith(
          color: TextColors.inverse,
          fontSize: size * 0.38,
        ),
      ),
    );
    final double resolvedRadius = cornerRadius ?? radiusFor(size);
    final ShapeBorder shape = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(resolvedRadius),
    );
    // Borda desenhada como foreground após o recorte para contornar a foto sem ser sobreposta por ela.
    final ShapeBorder ringShape = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(resolvedRadius),
      side: BorderSide(
        color: ringColor ?? const Color(0x00000000),
        width: ringWidth,
      ),
    );
    final Widget avatar = Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(color: colorFor(seed), shape: shape),
      foregroundDecoration: ringColor == null
          ? null
          : ShapeDecoration(shape: ringShape),
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: shape),
        child: _hasNetworkPhoto
            ? Image.network(
                photoUrl!,
                fit: BoxFit.cover,
                errorBuilder: (
                  BuildContext context,
                  Object error,
                  StackTrace? stack,
                ) => fallback,
              )
            : fallback,
      ),
    );
    return Opacity(opacity: dimmed ? Opacities.staleMarker : 1, child: avatar);
  }
}
