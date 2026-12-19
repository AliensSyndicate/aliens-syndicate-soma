import 'package:flutter/material.dart';

import 'package:flutter/services.dart';

import 'tokens/tokens.dart';

final _pressOverlay = WidgetStateProperty.resolveWith<Color?>(
  (states) => states.contains(WidgetState.pressed) ? InkTone.transparent : null,
);

final _silentButton = ButtonStyle(
  enableFeedback: false,
  splashFactory: NoSplash.splashFactory,
  overlayColor: _pressOverlay,
);

ThemeData appTheme() {
  const ink = InkTone.text;
  const base = InkTone.canvas;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: InkTone.green,
        brightness: Brightness.dark,
      ).copyWith(
        primary: InkTone.green,
        onPrimary: InkTone.canvas,
        surface: base,
        onSurface: ink,
        surfaceContainerHigh: base,
        surfaceContainerLow: base,
        secondary: InkTone.blue,
        onSecondary: base,
        secondaryContainer: InkTone.blue,
        tertiary: InkTone.lilac,
        onTertiary: base,
        tertiaryContainer: InkTone.purple,
        outline: InkTone.border,
        outlineVariant: InkTone.border,
        primaryContainer: InkTone.deepGreen,
        onPrimaryContainer: base,
        surfaceContainer: InkTone.panel,
        surfaceContainerHighest: InkTone.border,
        onSecondaryContainer: InkTone.canvas,
        error: InkTone.red,
      );
  return ThemeData(
    fontFamily: Type.family,
    colorScheme: scheme,
    scaffoldBackgroundColor: base,
    splashFactory: NoSplash.splashFactory,
    splashColor: InkTone.transparent,
    highlightColor: InkTone.transparent,
    tooltipTheme: const TooltipThemeData(enableFeedback: false),
    listTileTheme: const ListTileThemeData(enableFeedback: false),
    switchTheme: SwitchThemeData(overlayColor: _pressOverlay),
    textButtonTheme: TextButtonThemeData(
      style: _silentButton.merge(
        TextButton.styleFrom(foregroundColor: InkTone.blue),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: _silentButton.merge(
        OutlinedButton.styleFrom(
          foregroundColor: InkTone.lilac,
          side: const BorderSide(color: InkTone.purple, width: Lines.thin),
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(style: _silentButton),
    elevatedButtonTheme: ElevatedButtonThemeData(style: _silentButton),
    visualDensity: VisualDensity.standard,
    dividerTheme: DividerThemeData(
      color: InkTone.border,
      thickness: Lines.thin,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: _silentButton.merge(
        FilledButton.styleFrom(
          backgroundColor: InkTone.green,
          foregroundColor: InkTone.canvas,
          minimumSize: const Size(0, Dim.tap),
          textStyle: Type.lead,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: base,
      border: OutlineInputBorder(
        borderSide: BorderSide.none,
        borderRadius: Corners.field,
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: base,
      surfaceTintColor: InkTone.transparent,
    ),
    datePickerTheme: const DatePickerThemeData(
      backgroundColor: base,
      surfaceTintColor: InkTone.transparent,
    ),
    timePickerTheme: const TimePickerThemeData(backgroundColor: base),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: base,
      modalBackgroundColor: base,
      surfaceTintColor: InkTone.transparent,
      showDragHandle: true,
    ),
    iconTheme: IconThemeData(color: ink, size: Dim.icon),
  );
}

class SystemBars extends StatelessWidget {
  final Widget child;
  const SystemBars({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: InkTone.transparent,
        statusBarBrightness: Brightness.dark,
        statusBarIconBrightness: Brightness.light,
        systemStatusBarContrastEnforced: false,
        systemNavigationBarColor: InkTone.transparent,
        systemNavigationBarDividerColor: InkTone.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarContrastEnforced: false,
      ),
      child: ColoredBox(color: theme.scaffoldBackgroundColor, child: child),
    );
  }
}
