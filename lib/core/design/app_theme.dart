import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';

/// Dark-only Material theme assembled exclusively from design tokens.
abstract final class AppTheme {
  static ThemeData dark() {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.dark,
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      error: AppColors.danger,
      surface: BackgroundColors.surface,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      fontFamily: FontFamilies.primary,
      scaffoldBackgroundColor: BackgroundColors.screen,
      dividerColor: BorderColors.divider,
      splashFactory: InkSparkle.splashFactory,
      textTheme: const TextTheme(
        displaySmall: TextStyles.display,
        headlineSmall: TextStyles.headline,
        titleLarge: TextStyles.title,
        titleMedium: TextStyles.subtitle,
        bodyLarge: TextStyles.body,
        bodyMedium: TextStyles.body,
        bodySmall: TextStyles.footnote,
        labelLarge: TextStyles.button,
        labelSmall: TextStyles.caption,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: BackgroundColors.screen,
        foregroundColor: TextColors.primary,
        elevation: Elevations.none,
        scrolledUnderElevation: Elevations.none,
        centerTitle: true,
        titleTextStyle: TextStyles.subtitle,
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: BackgroundColors.surfaceMuted,
        contentTextStyle: TextStyle(
          color: TextColors.primary,
          fontSize: FontSizes.body,
        ),
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: AppColors.primary,
        thumbColor: AppColors.primary,
        inactiveTrackColor: BorderColors.subtle,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.primary),
      textSelectionTheme: const TextSelectionThemeData(cursorColor: AppColors.primary),
    );
  }
}
