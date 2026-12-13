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
    final int hash = seed.codeUnits.fold<int>(0, (int a, int b) => (a * 31 + b) & 0x7fffffff);
    return AppColors.avatarPalette[hash % AppColors.avatarPalette.length];
  }

  bool get _hasNetworkPhoto => photoUrl != null && photoUrl!.startsWith('http');

  @override
  Widget build(BuildContext context) {
    final Widget fallback = Center(
      child: Text(
        initials,
        style: TextStyles.bodyStrong.copyWith(color: TextColors.inverse, fontSize: size * 0.38),
      ),
    );
    final BorderSide ring = ringColor == null ? BorderSide.none : BorderSide(color: ringColor!, width: ringWidth);
    final Decoration decoration = cornerRadius == null
        ? BoxDecoration(
            shape: BoxShape.circle,
            color: colorFor(seed),
            border: ringColor == null ? null : Border.all(color: ringColor!, width: ringWidth),
          )
        : ShapeDecoration(
            color: colorFor(seed),
            shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(cornerRadius!), side: ring),
          );
    final Widget avatar = Container(
      width: size,
      height: size,
      decoration: decoration,
      clipBehavior: Clip.antiAlias,
      child: _hasNetworkPhoto
          ? Image.network(
              photoUrl!,
              fit: BoxFit.cover,
              errorBuilder: (BuildContext context, Object error, StackTrace? stack) => fallback,
            )
          : fallback,
    );
    return Opacity(opacity: dimmed ? Opacities.staleMarker : 1, child: avatar);
  }
}
