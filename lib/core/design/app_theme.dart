import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';

abstract final class AppTheme {
  static ThemeData light() {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      error: AppColors.danger,
      surface: BackgroundColors.surface,
      onSurface: TextColors.primary,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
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
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: BackgroundColors.snackbar,
        contentTextStyle: TextStyle(
          color: TextColors.inverse,
          fontSize: FontSizes.body,
        ),
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: AppColors.primaryDark,
        thumbColor: AppColors.primary,
        inactiveTrackColor: BorderColors.subtle,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primaryDark,
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.primaryDark,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: BackgroundColors.input,
        contentPadding: Paddings.input,
        hintStyle: TextStyles.body.copyWith(color: TextColors.tertiary),
        errorStyle: TextStyles.caption.copyWith(color: TextColors.danger),
        border: const OutlineInputBorder(
          borderRadius: Radii.chip,
          borderSide: BorderSide.none,
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: Radii.chip,
          borderSide: BorderSide.none,
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: Radii.chip,
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
