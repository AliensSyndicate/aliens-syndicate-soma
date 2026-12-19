import 'package:flutter/material.dart';

import 'tokens/tokens.dart';

ThemeData appTheme(bool dark) {
  final surface = dark ? InkTone.coal : InkTone.white;
  final ink = dark ? InkTone.white : InkTone.black;
  final base = dark ? InkTone.night : InkTone.canvas;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: InkTone.lime,
        brightness: dark ? Brightness.dark : Brightness.light,
      ).copyWith(
        primary: dark ? InkTone.lime : InkTone.success,
        onPrimary: dark ? InkTone.black : InkTone.white,
        surface: surface,
        onSurface: ink,
        surfaceContainerHigh: surface,
        surfaceContainerLow: base,
        secondaryContainer: InkTone.lime,
        onSecondaryContainer: InkTone.black,
        error: dark ? InkTone.pink : InkTone.error,
      );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: base,
    visualDensity: VisualDensity.standard,
    dividerTheme: DividerThemeData(
      color: ink.withValues(alpha: Alpha.tint),
      thickness: Lines.thin,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: InkTone.lime,
        foregroundColor: InkTone.black,
        minimumSize: const Size(0, Dim.tap),
        textStyle: Type.lead,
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
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: surface,
      showDragHandle: true,
    ),
    iconTheme: IconThemeData(color: ink, size: Dim.icon),
  );
}
