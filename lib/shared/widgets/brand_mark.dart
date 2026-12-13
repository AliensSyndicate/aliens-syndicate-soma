import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'app_icon.dart';

/// Placeholder app mark (owner replaces it with the final Bruci logo).
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = Sizes.brandMark, this.inverted = false});

  final double size;
  final bool inverted;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: inverted ? BackgroundColors.surface : AppColors.primary,
        ),
        child: Center(
          child: AppIcon(
            AppIcons.tabLocation,
            size: size * 0.5,
            color: inverted ? AppColors.primaryInk : AppColors.onPrimary,
          ),
        ),
      );
}
