import 'package:flutter/material.dart';

import 'tokens.dart';

/// Material theme assembled exclusively from design tokens.
abstract final class AppTheme {
  static ThemeData light() {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      error: AppColors.danger,
      surface: BackgroundColors.surface,
    );
    return ThemeData(
      useMaterial3: true,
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
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: TextColors.primary,
        contentTextStyle: TextStyle(
          color: TextColors.inverse,
          fontSize: FontSizes.body,
        ),
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: AppColors.primaryInk,
        thumbColor: AppColors.primaryInk,
        inactiveTrackColor: BorderColors.subtle,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.primaryInk),
      textSelectionTheme: const TextSelectionThemeData(cursorColor: AppColors.primaryInk),
    );
  }
}
