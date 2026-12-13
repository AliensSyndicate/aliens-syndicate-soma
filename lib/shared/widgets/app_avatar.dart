import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';

/// Round member picture: the photo when available, otherwise initials on a
/// colour derived from the member id.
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

  /// When set the picture is a squircle with this corner radius instead of a
  /// circle (map pins).
  final double? cornerRadius;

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
    final ShapeBorder shape = cornerRadius == null
        ? const CircleBorder()
        : RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(cornerRadius!),
          );
    // The ring is painted as a foreground, so it sits over the picture and the
    // picture is clipped to the same outline: the border outlines it exactly.
    final ShapeBorder ringShape = cornerRadius == null
        ? CircleBorder(
            side: BorderSide(
              color: ringColor ?? const Color(0x00000000),
              width: ringWidth,
            ),
          )
        : RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(cornerRadius!),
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
