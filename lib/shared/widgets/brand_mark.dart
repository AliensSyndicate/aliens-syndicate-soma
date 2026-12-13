import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/design/tokens.dart';

/// The Bruci mascot (assets/images/logo.svg) on a round badge.
///
/// [inverted] puts it on a dark badge with the lime logo; otherwise the badge
/// is lime with the dark logo.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = Sizes.brandMark, this.inverted = false});

  static const String asset = 'assets/images/logo.svg';

  final double size;
  final bool inverted;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: inverted ? BackgroundColors.surface : AppColors.primary,
          border: inverted ? Border.all(color: BorderColors.subtle, width: BorderWidths.thin) : null,
        ),
        padding: EdgeInsets.all(size * 0.12),
        child: SvgPicture.asset(
          asset,
          fit: BoxFit.contain,
          colorFilter: ColorFilter.mode(inverted ? AppColors.primary : AppColors.onPrimary, BlendMode.srcIn),
          semanticsLabel: 'Bruci',
        ),
      );
}
