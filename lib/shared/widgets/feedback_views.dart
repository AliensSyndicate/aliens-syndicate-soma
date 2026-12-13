import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'app_button.dart';
import 'app_icon.dart';

/// Empty state: illustration icon, title, message and optional action.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  final AppIconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
        padding: Paddings.screenAll,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: Sizes.emptyIllustration,
              height: Sizes.emptyIllustration,
              decoration: const BoxDecoration(color: BackgroundColors.brandSoft, shape: BoxShape.circle),
              child: Center(child: AppIcon(icon, size: IconSizes.xl, color: AppColors.primary)),
            ),
            const SizedBox(height: Spacings.lg),
            Text(title, style: TextStyles.subtitle, textAlign: TextAlign.center),
            if (message != null) ...<Widget>[
              const SizedBox(height: Spacings.xs),
              Text(message!, style: TextStyles.bodySecondary, textAlign: TextAlign.center),
            ],
            if (actionLabel != null && onAction != null) ...<Widget>[
              const SizedBox(height: Spacings.lg),
              AppButton(label: actionLabel!, onPressed: onAction, expand: false, small: true),
            ],
          ],
        ),
      );
}

/// Inline error banner with an optional retry action.
class ErrorMessage extends StatelessWidget {
  const ErrorMessage({super.key, required this.message, this.retryLabel, this.onRetry, this.onDismiss});

  final String message;
  final String? retryLabel;
  final VoidCallback? onRetry;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) => Container(
        padding: Paddings.cardCompact,
        decoration: BoxDecoration(
          color: AppColors.dangerSoft,
          borderRadius: Radii.card,
          border: Border.all(color: BorderColors.error, width: BorderWidths.hairline),
        ),
        child: Row(
          children: <Widget>[
            const AppIcon(AppIcons.warning, size: IconSizes.sm, color: AppColors.danger),
            const SizedBox(width: Spacings.sm),
            Expanded(child: Text(message, style: TextStyles.footnote.copyWith(color: TextColors.danger))),
            if (onRetry != null && retryLabel != null)
              TextButton(
                onPressed: onRetry,
                child: Text(retryLabel!, style: TextStyles.footnote.copyWith(color: TextColors.brand)),
              ),
            if (onDismiss != null)
              GestureDetector(
                onTap: onDismiss,
                child: const AppIcon(AppIcons.close, size: IconSizes.sm, color: TextColors.danger),
              ),
          ],
        ),
      );
}

/// Info banner (warnings that are not errors, e.g. location paused).
class InfoBanner extends StatelessWidget {
  const InfoBanner({super.key, required this.message, this.icon = AppIcons.info, this.actionLabel, this.onAction});

  final String message;
  final AppIconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Container(
        padding: Paddings.cardCompact,
        decoration: const BoxDecoration(color: BackgroundColors.warningSoft, borderRadius: Radii.card),
        child: Row(
          children: <Widget>[
            AppIcon(icon, size: IconSizes.sm, color: AppColors.warning),
            const SizedBox(width: Spacings.sm),
            Expanded(child: Text(message, style: TextStyles.footnote.copyWith(color: TextColors.primary))),
            if (actionLabel != null && onAction != null)
              TextButton(
                onPressed: onAction,
                child: Text(actionLabel!, style: TextStyles.footnote.copyWith(color: TextColors.brand)),
              ),
          ],
        ),
      );
}

void showAppSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), duration: MotionDurations.snackBar, margin: Margins.snackBar));
}
