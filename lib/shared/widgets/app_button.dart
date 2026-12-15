import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'app_icon.dart';
import 'glass_surface.dart';
import 'loading_indicator.dart';
import 'spring_motion.dart';

enum AppButtonVariant { primary, secondary, outline, text, danger, google, apple, onBrand }

class _ButtonColors {
  const _ButtonColors(this.background, this.foreground, this.border, {this.glass = false});

  final Color background;
  final Color foreground;
  final Color? border;

  final bool glass;
}

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.loading = false,
    this.expand = true,
    this.small = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppIconData? icon;
  final bool loading;
  final bool expand;
  final bool small;

  _ButtonColors get _colors => switch (variant) {
        AppButtonVariant.primary => const _ButtonColors(AppColors.primary, AppColors.onPrimary, null),
        AppButtonVariant.secondary =>
          const _ButtonColors(Glass.tint, TextColors.brand, null, glass: true),
        AppButtonVariant.outline => const _ButtonColors(Glass.tint, TextColors.brand, null, glass: true),
        AppButtonVariant.text => const _ButtonColors(Colors.transparent, TextColors.brand, null),
        AppButtonVariant.danger => _ButtonColors(
            AppColors.danger.withValues(alpha: 0.78), TextColors.inverse, null, glass: true),
        AppButtonVariant.google =>
          const _ButtonColors(BackgroundColors.googleButton, TextColors.googleButton, BorderColors.googleButton),
        AppButtonVariant.apple =>
          const _ButtonColors(BackgroundColors.appleButton, TextColors.appleButton, BorderColors.subtle),
        AppButtonVariant.onBrand => const _ButtonColors(Glass.tint, TextColors.brand, null, glass: true),
      };

  @override
  Widget build(BuildContext context) {
    final _ButtonColors c = _colors;
    final bool enabled = onPressed != null && !loading;
    final Widget content = loading
        ? LoadingIndicator(size: Sizes.loaderSmall, color: c.foreground)
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                AppIcon(icon!, size: IconSizes.sm, color: c.foreground),
                const SizedBox(width: Spacings.sm),
              ],
              Flexible(
                child: Text(
                  label,
                  style: TextStyles.button.copyWith(color: c.foreground),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );
    final bool transparent = variant == AppButtonVariant.text;
    final bool isPrimaryBrand = variant == AppButtonVariant.primary;
    final bool filled = !transparent && !c.glass && !isPrimaryBrand;
    final Widget ink = Material(
      color: filled ? c.background : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: Radii.button,
        side: c.border == null || c.glass
            ? BorderSide.none
            : BorderSide(color: c.border!, width: BorderWidths.thin),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onPressed : null,
        child: Padding(
          padding: small ? Paddings.buttonSmall : Paddings.button,
          child: Center(widthFactor: 1, child: content),
        ),
      ),
    );
    return SpringPress(
      enabled: enabled,
      child: AnimatedOpacity(
        duration: MotionDurations.fast,
        opacity: enabled || loading ? 1 : Opacities.disabled,
        child: SizedBox(
          width: expand ? double.infinity : null,
          height: small ? Heights.buttonSmall : Heights.button,
          child: c.glass
              ? GlassSurface(
                  borderRadius: Radii.button,
                  color: c.background,
                  child: ink,
                )
              : isPrimaryBrand
              ? DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: BackgroundColors.brandGradient,
                    borderRadius: Radii.button,
                  ),
                  child: ink,
                )
              : ink,
        ),
      ),
    );
  }
}
