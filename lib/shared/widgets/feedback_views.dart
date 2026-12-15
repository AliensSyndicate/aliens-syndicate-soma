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
          decoration: const BoxDecoration(
            color: BackgroundColors.brandSoft,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: AppIcon(icon, size: IconSizes.xl, color: AppColors.primary),
          ),
        ),
        const SizedBox(height: Spacings.lg),
        Text(title, style: TextStyles.subtitle, textAlign: TextAlign.center),
        if (message != null) ...<Widget>[
          const SizedBox(height: Spacings.xs),
          Text(
            message!,
            style: TextStyles.bodySecondary,
            textAlign: TextAlign.center,
          ),
        ],
        if (actionLabel != null && onAction != null) ...<Widget>[
          const SizedBox(height: Spacings.lg),
          AppButton(
            label: actionLabel!,
            onPressed: onAction,
            expand: false,
            small: true,
          ),
        ],
      ],
    ),
  );
}

/// Inline error banner with an optional retry action.
class ErrorMessage extends StatelessWidget {
  const ErrorMessage({
    super.key,
    required this.message,
    this.retryLabel,
    this.onRetry,
    this.onDismiss,
  });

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
      border: Border.all(
        color: BorderColors.error,
        width: BorderWidths.hairline,
      ),
    ),
    child: Row(
      children: <Widget>[
        const AppIcon(
          AppIcons.warning,
          size: IconSizes.sm,
          color: AppColors.danger,
        ),
        const SizedBox(width: Spacings.sm),
        Expanded(
          child: Text(
            message,
            style: TextStyles.footnote.copyWith(color: TextColors.danger),
          ),
        ),
        if (onRetry != null && retryLabel != null)
          TextButton(
            onPressed: onRetry,
            child: Text(
              retryLabel!,
              style: TextStyles.footnote.copyWith(color: TextColors.brand),
            ),
          ),
        if (onDismiss != null)
          GestureDetector(
            onTap: onDismiss,
            child: const AppIcon(
              AppIcons.close,
              size: IconSizes.sm,
              color: TextColors.danger,
            ),
          ),
      ],
    ),
  );
}

/// Info banner (warnings that are not errors, e.g. location paused).
class InfoBanner extends StatelessWidget {
  const InfoBanner({
    super.key,
    required this.message,
    this.icon = AppIcons.info,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final AppIconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Container(
    padding: Paddings.cardCompact,
    decoration: const BoxDecoration(
      color: BackgroundColors.warningSoft,
      borderRadius: Radii.card,
    ),
    child: Row(
      children: <Widget>[
        AppIcon(icon, size: IconSizes.sm, color: AppColors.warning),
        const SizedBox(width: Spacings.sm),
        Expanded(
          child: Text(
            message,
            style: TextStyles.footnote.copyWith(color: TextColors.primary),
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            child: Text(
              actionLabel!,
              style: TextStyles.footnote.copyWith(color: TextColors.brand),
            ),
          ),
      ],
    ),
  );
}

void showAppSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        duration: MotionDurations.snackBar,
        margin: Margins.snackBar,
      ),
    );
}

/// Plain text, no background, that fades in at the centre of the screen,
/// holds, then fades out on its own: green when [positive], red otherwise.
/// For a status change with no further action, such as toggling location
/// sharing.
void showCenterToast(
  BuildContext context,
  String message, {
  required bool positive,
}) {
  final OverlayState overlay = Overlay.of(context);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (BuildContext context) => _CenterToast(
      message: message,
      positive: positive,
      onDone: () => entry.remove(),
    ),
  );
  overlay.insert(entry);
}

class _CenterToast extends StatefulWidget {
  const _CenterToast({
    required this.message,
    required this.positive,
    required this.onDone,
  });

  final String message;
  final bool positive;
  final VoidCallback onDone;

  @override
  State<_CenterToast> createState() => _CenterToastState();
}

class _CenterToastState extends State<_CenterToast> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      setState(() => _visible = true);
      await Future<void>.delayed(MotionDurations.centerToast);
      if (!mounted) return;
      setState(() => _visible = false);
      await Future<void>.delayed(MotionDurations.normal);
      widget.onDone();
    });
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    // An overlay entry has no Material above it, which would draw the text
    // with the yellow double underline; a transparent Material fixes that.
    child: Material(
      type: MaterialType.transparency,
      child: Center(
        child: AnimatedScale(
          scale: _visible ? 1.0 : 0.84,
          duration: _visible ? MotionDurations.spring : MotionDurations.normal,
          curve: _visible ? MotionCurves.spring : MotionCurves.exit,
          child: AnimatedOpacity(
            opacity: _visible ? 1 : 0,
            duration: MotionDurations.normal,
            curve: Curves.easeOut,
            child: Text(
              widget.message,
              style: TextStyles.bodyStrong.copyWith(
                color: widget.positive ? TextColors.success : TextColors.danger,
                decoration: TextDecoration.none,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    ),
  );
}
