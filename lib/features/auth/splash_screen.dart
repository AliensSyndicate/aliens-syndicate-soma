import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../shared/widgets/brand_mark.dart';
import '../../shared/widgets/loading_indicator.dart';

/// Shown while the session is being restored.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: BackgroundColors.brand,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const BrandMark(inverted: true),
              const SizedBox(height: Spacings.lg),
              Text(context.l10n.appName, style: TextStyles.display.copyWith(color: TextColors.inverse)),
              const SizedBox(height: Spacings.xl),
              const LoadingIndicator(color: AppColors.onPrimary),
            ],
          ),
        ),
      );
}
