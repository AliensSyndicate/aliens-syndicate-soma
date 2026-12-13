import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'app_button.dart';
import 'glass_surface.dart';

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

Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  String? message,
  required String confirmLabel,
  required String cancelLabel,
  bool destructive = false,
}) async =>
    await showDialog<bool>(
      context: context,
      barrierColor: AppColors.scrim.withValues(alpha: Opacities.scrim),
      builder: (_) => AppDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        destructive: destructive,
      ),
    ) ??
    false;

Future<void> showInfoDialog(BuildContext context, {required String title, String? message, required String okLabel}) =>
    showDialog<bool>(
      context: context,
      barrierColor: AppColors.scrim.withValues(alpha: Opacities.scrim),
      builder: (_) => AppDialog(title: title, message: message, confirmLabel: okLabel),
    );
