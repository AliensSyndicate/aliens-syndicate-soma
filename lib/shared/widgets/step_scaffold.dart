import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'app_button.dart';
import 'app_icon.dart';

/// Layout shared by onboarding and form steps: title, subtitle, content and
/// a bottom call to action, with optional back and skip.
class StepScaffold extends StatelessWidget {
  const StepScaffold({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
    required this.primaryLabel,
    required this.onPrimary,
    this.primaryLoading = false,
    this.secondaryLabel,
    this.onSecondary,
    this.onBack,
    this.progress,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final String primaryLabel;
  final VoidCallback? onPrimary;
  final bool primaryLoading;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final VoidCallback? onBack;

  /// 0..1 progress through the flow, drawn as a thin bar.
  final double? progress;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: BackgroundColors.screen,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (progress != null)
                LinearProgressIndicator(
                  value: progress,
                  minHeight: Heights.progressBar,
                  backgroundColor: BackgroundColors.surfaceMuted,
                ),
              SizedBox(
                height: Heights.topBar,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: onBack == null
                      ? null
                      : IconButton(onPressed: onBack, icon: const AppIcon(AppIcons.back)),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: Paddings.screen,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(title, style: TextStyles.headline),
                      if (subtitle != null) ...<Widget>[
                        const SizedBox(height: Spacings.sm),
                        Text(subtitle!, style: TextStyles.bodySecondary),
                      ],
                      const SizedBox(height: Spacings.xl),
                      child,
                    ],
                  ),
                ),
              ),
              Padding(
                padding: Margins.bottomAction,
                child: Column(
                  children: <Widget>[
                    AppButton(label: primaryLabel, onPressed: onPrimary, loading: primaryLoading),
                    if (secondaryLabel != null) ...<Widget>[
                      const SizedBox(height: Spacings.sm),
                      AppButton(label: secondaryLabel!, onPressed: onSecondary, variant: AppButtonVariant.text),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}
