import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'app_icon.dart';
import 'loading_indicator.dart';

enum AppButtonVariant { primary, secondary, outline, text, danger, google, apple, onBrand }

class _ButtonColors {
  const _ButtonColors(this.background, this.foreground, this.border);

  final Color background;
  final Color foreground;
  final Color? border;
}

/// Pill-shaped button used for every call to action.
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
          const _ButtonColors(BackgroundColors.brandSoft, TextColors.brand, null),
        AppButtonVariant.outline =>
          const _ButtonColors(BackgroundColors.surface, TextColors.brand, BorderColors.focus),
        AppButtonVariant.text => const _ButtonColors(BackgroundColors.surface, TextColors.brand, null),
        AppButtonVariant.danger => const _ButtonColors(AppColors.danger, TextColors.inverse, null),
        AppButtonVariant.google =>
          const _ButtonColors(BackgroundColors.googleButton, TextColors.googleButton, BorderColors.googleButton),
        AppButtonVariant.apple =>
          const _ButtonColors(BackgroundColors.appleButton, TextColors.appleButton, null),
        AppButtonVariant.onBrand => const _ButtonColors(BackgroundColors.surface, TextColors.brand, null),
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
    return AnimatedOpacity(
      duration: MotionDurations.fast,
      opacity: enabled || loading ? 1 : Opacities.disabled,
      child: SizedBox(
        width: expand ? double.infinity : null,
        height: small ? Heights.buttonSmall : Heights.button,
        child: Material(
          color: transparent ? Colors.transparent : c.background,
          shape: RoundedRectangleBorder(
            borderRadius: Radii.button,
            side: c.border == null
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
        ),
      ),
    );
  }
}
