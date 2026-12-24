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

// Mesma borda do item da lista de Resumo: cor da divisa, espessura de campo e cantos de cartão.
OutlineInputBorder _inputBorder(Color color) => OutlineInputBorder(
  borderSide: BorderSide(color: color, width: Lines.field),
  borderRadius: Corners.card,
);

// Mesma borda dos campos e dos itens: botões primário e secundário usam esta moldura.
final _buttonSide = BorderSide(color: InkTone.border, width: Lines.field);
final _buttonShape = RoundedRectangleBorder(
  borderRadius: Corners.card,
  side: _buttonSide,
);

ThemeData appTheme() {
  const ink = InkTone.text;
  const base = InkTone.canvas;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: InkTone.blue,
        brightness: Brightness.dark,
      ).copyWith(
        primary: InkTone.blue,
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
        primaryContainer: InkTone.deepBlue,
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
    switchTheme: SwitchThemeData(
      overlayColor: _pressOverlay,
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? InkTone.canvas : InkTone.text,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? InkTone.green : InkTone.panel,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? InkTone.green
            : InkTone.border,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: _silentButton.merge(
        TextButton.styleFrom(foregroundColor: InkTone.blue),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: _silentButton.merge(
        OutlinedButton.styleFrom(
          foregroundColor: InkTone.lilac,
          side: _buttonSide,
          shape: _buttonShape,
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
          backgroundColor: InkTone.blue,
          foregroundColor: InkTone.canvas,
          minimumSize: const Size(0, Dim.tap),
          textStyle: Type.lead,
          // Sem contorno: a borda seria a cor do próprio botão, sem efeito visível.
          side: BorderSide.none,
          shape: RoundedRectangleBorder(borderRadius: Corners.card),
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: InkTone.panel,
      contentPadding: Pad.input,
      border: _inputBorder(InkTone.border),
      enabledBorder: _inputBorder(InkTone.border),
      focusedBorder: _inputBorder(InkTone.blue),
      errorBorder: _inputBorder(InkTone.red),
      focusedErrorBorder: _inputBorder(InkTone.red),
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
      showDragHandle: false,
      shape: RoundedRectangleBorder(),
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

ThemeData formTheme(BuildContext context, Color accent) {
  final theme = Theme.of(context);
  return theme.copyWith(
    colorScheme: theme.colorScheme.copyWith(
      primary: accent,
      secondary: accent,
      primaryContainer: accent,
    ),
    iconTheme: theme.iconTheme.copyWith(color: accent),
    inputDecorationTheme: theme.inputDecorationTheme.copyWith(
      focusedBorder: _inputBorder(accent),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: accent,
      selectionHandleColor: accent,
      selectionColor: accent.withValues(alpha: Alpha.tint),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: (theme.filledButtonTheme.style ?? const ButtonStyle()).copyWith(
        backgroundColor: WidgetStatePropertyAll(accent),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: (theme.textButtonTheme.style ?? const ButtonStyle()).copyWith(
        foregroundColor: WidgetStatePropertyAll(accent),
      ),
    ),
    listTileTheme: theme.listTileTheme.copyWith(iconColor: accent),
    expansionTileTheme: theme.expansionTileTheme.copyWith(
      iconColor: accent,
      collapsedIconColor: accent,
    ),
  );
}

ThemeData cartTheme(BuildContext context, [Color accent = InkTone.red]) {
  final theme = formTheme(context, accent);
  if (theme.brightness == Brightness.dark) return theme;
  final ink = theme.colorScheme.onSurface;
  return theme.copyWith(
    colorScheme: theme.colorScheme.copyWith(onPrimary: ink),
    iconTheme: theme.iconTheme.copyWith(color: ink),
    listTileTheme: theme.listTileTheme.copyWith(iconColor: ink),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: ink),
    ),
    inputDecorationTheme: theme.inputDecorationTheme.copyWith(
      filled: true,
      fillColor: InkTone.panel,
      labelStyle: Type.input,
      hintStyle: Type.input.copyWith(color: InkTone.muted),
      prefixIconColor: InkTone.text,
    ),
  );
}
