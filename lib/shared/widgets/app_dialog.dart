import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'app_button.dart';
import 'glass_surface.dart';
import 'map_markers.dart';

/// Glass dialog with title, message and up to two actions.
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    required this.title,
    this.message,
    this.content,
    required this.confirmLabel,
    this.cancelLabel,
    this.destructive = false,
  });

  final String title;
  final String? message;
  final Widget? content;
  final String confirmLabel;
  final String? cancelLabel;
  final bool destructive;

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: Margins.dialogInset,
        child: GlassSurface(
          borderRadius: Radii.dialog,
          color: Glass.sheetTint,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Widths.dialogMax),
            child: Padding(
              padding: Paddings.dialog,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(title, style: TextStyles.title, textAlign: TextAlign.center),
                  if (message != null) ...<Widget>[
                    const SizedBox(height: Spacings.sm),
                    Text(message!, style: TextStyles.bodySecondary, textAlign: TextAlign.center),
                  ],
                  if (content != null) ...<Widget>[const SizedBox(height: Spacings.lg), content!],
                  const SizedBox(height: Spacings.xl),
                  AppButton(
                    label: confirmLabel,
                    variant: destructive ? AppButtonVariant.danger : AppButtonVariant.primary,
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                  if (cancelLabel != null) ...<Widget>[
                    const SizedBox(height: Spacings.sm),
                    AppButton(
                      label: cancelLabel!,
                      variant: AppButtonVariant.text,
                      onPressed: () => Navigator.of(context).pop(false),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
}

Future<T?> _showAnimatedDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  final bool reduced = reduceMotion(context);
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: AppColors.scrim.withValues(alpha: Opacities.scrim),
    transitionDuration: reduced ? Duration.zero : MotionDurations.spring,
    pageBuilder: (BuildContext ctx, _, _) => builder(ctx),
    transitionBuilder:
        (
          BuildContext ctx,
          Animation<double> animation,
          Animation<double> secondaryAnimation,
          Widget child,
        ) {
          if (reduced) return child;
          final bool closing = animation.status == AnimationStatus.reverse;
          final Animation<double> scale =
              Tween<double>(begin: closing ? 0.92 : 0.86, end: 1.0).animate(
                CurvedAnimation(
                  parent: animation,
                  curve: MotionCurves.springSoft,
                  reverseCurve: MotionCurves.exit,
                ),
              );
          final Animation<double> fade = CurvedAnimation(
            parent: animation,
            curve: const Interval(0.0, 0.55, curve: Curves.easeOut),
            reverseCurve: MotionCurves.exit,
          );
          return FadeTransition(
            opacity: fade,
            child: ScaleTransition(scale: scale, child: child),
          );
        },
  );
}

Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  String? message,
  required String confirmLabel,
  required String cancelLabel,
  bool destructive = false,
}) async =>
    await _showAnimatedDialog<bool>(
      context,
      builder: (_) => AppDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        destructive: destructive,
      ),
    ) ??
    false;

Future<void> showInfoDialog(
  BuildContext context, {
  required String title,
  String? message,
  required String okLabel,
}) => _showAnimatedDialog<bool>(
  context,
  builder: (_) =>
      AppDialog(title: title, message: message, confirmLabel: okLabel),
);
