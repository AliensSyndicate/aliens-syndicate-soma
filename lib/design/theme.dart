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

OutlineInputBorder _inputBorder(Color color, [double width = Lines.field]) =>
    OutlineInputBorder(
      borderSide: BorderSide(color: color, width: width),
      borderRadius: Corners.field,
    );

class FadePageTransitionsBuilder extends PageTransitionsBuilder {
  const FadePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => FadeTransition(
    opacity: animation.drive(CurveTween(curve: Curves.easeOutCubic)),
    child: child,
  );
}

const _fadeTransitions = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: FadePageTransitionsBuilder(),
    TargetPlatform.iOS: FadePageTransitionsBuilder(),
    TargetPlatform.macOS: FadePageTransitionsBuilder(),
    TargetPlatform.linux: FadePageTransitionsBuilder(),
    TargetPlatform.windows: FadePageTransitionsBuilder(),
    TargetPlatform.fuchsia: FadePageTransitionsBuilder(),
  },
);

ThemeData appTheme() {
  const base = InkTone.canvas;
  const surface = InkTone.panel;
  const ink = InkTone.text;
  const muted = InkTone.muted;
  const border = InkTone.border;
  const inputEdge = InkTone.inputEdge;
  const focusEdge = InkTone.forest;
  const error = InkTone.red;
  const teal = InkTone.blue;
  const limeSoft = InkTone.limeSoft;

  final scheme = ColorScheme.fromSeed(
    seedColor: InkTone.lime,
    brightness: Brightness.light,
  ).copyWith(
    primary: InkTone.lime,
    onPrimary: InkTone.forest,
    primaryContainer: limeSoft,
    onPrimaryContainer: focusEdge,
    secondary: teal,
    onSecondary: InkTone.white,
    secondaryContainer: InkTone.tealSoft,
    onSecondaryContainer: focusEdge,
    tertiary: focusEdge,
    onTertiary: InkTone.white,
    tertiaryContainer: limeSoft,
    surface: base,
    onSurface: ink,
    onSurfaceVariant: muted,
    surfaceContainerLow: base,
    surfaceContainer: surface,
    surfaceContainerHigh: InkTone.surfaceAlt,
    surfaceContainerHighest: border,
    outline: border,
    outlineVariant: border,
    error: error,
    onError: InkTone.white,
  );

  const buttonShape = StadiumBorder();

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    fontFamily: Type.family,
    colorScheme: scheme,
    scaffoldBackgroundColor: base,
    pageTransitionsTheme: _fadeTransitions,
    splashFactory: NoSplash.splashFactory,
    splashColor: InkTone.transparent,
    highlightColor: InkTone.transparent,
    tooltipTheme: const TooltipThemeData(enableFeedback: false),
    listTileTheme: const ListTileThemeData(enableFeedback: false),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? focusEdge : inputEdge,
      ),
    ),
    switchTheme: SwitchThemeData(
      overlayColor: _pressOverlay,
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? InkTone.forest : InkTone.white,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? InkTone.lime : border,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? InkTone.lime : border,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: _silentButton.merge(
        TextButton.styleFrom(
          foregroundColor: focusEdge,
          shape: buttonShape,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: _silentButton.merge(
        OutlinedButton.styleFrom(
          foregroundColor: focusEdge,
          backgroundColor: base,
          side: const BorderSide(color: border, width: Lines.field),
          shape: buttonShape,
          minimumSize: const Size(0, Dim.tap),
          textStyle: Type.lead,
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(style: _silentButton),
    elevatedButtonTheme: ElevatedButtonThemeData(style: _silentButton),
    visualDensity: VisualDensity.standard,
    dividerTheme: const DividerThemeData(
      color: InkTone.transparent,
      thickness: 0,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: _silentButton.merge(
        FilledButton.styleFrom(
          backgroundColor: InkTone.lime,
          foregroundColor: InkTone.forest,
          disabledBackgroundColor: border,
          disabledForegroundColor: muted,
          minimumSize: const Size(0, Dim.tap),
          textStyle: Type.lead,
          elevation: 0,
          side: BorderSide.none,
          shape: buttonShape,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: base,
      hintStyle: Type.input.copyWith(color: muted),
      contentPadding: Pad.input,
      border: _inputBorder(border),
      enabledBorder: _inputBorder(border),
      focusedBorder: _inputBorder(focusEdge, Lines.strong),
      errorBorder: _inputBorder(error),
      focusedErrorBorder: _inputBorder(error, Lines.strong),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: base,
      surfaceTintColor: InkTone.transparent,
      shape: RoundedRectangleBorder(borderRadius: Corners.panel),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: base,
      surfaceTintColor: InkTone.transparent,
      headerBackgroundColor: limeSoft,
      headerForegroundColor: focusEdge,
      todayBorder: const BorderSide(color: focusEdge, width: Lines.focus),
      todayForegroundColor: const WidgetStatePropertyAll(focusEdge),
      confirmButtonStyle: TextButton.styleFrom(foregroundColor: focusEdge),
      cancelButtonStyle: TextButton.styleFrom(foregroundColor: muted),
    ),
    timePickerTheme: const TimePickerThemeData(
      backgroundColor: base,
      dialBackgroundColor: surface,
      dialHandColor: InkTone.lime,
      dialTextColor: ink,
      entryModeIconColor: focusEdge,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: base,
      modalBackgroundColor: base,
      surfaceTintColor: InkTone.transparent,
      showDragHandle: false,
      shape: RoundedRectangleBorder(borderRadius: Corners.sheet),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: InkTone.lime,
      linearTrackColor: border,
      linearMinHeight: Dim.chart,
      borderRadius: Corners.pill,
      stopIndicatorColor: InkTone.transparent,
      trackGap: 0,
    ),
    iconTheme: const IconThemeData(color: ink, size: Dim.icon),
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
        statusBarBrightness: Brightness.light,
        statusBarIconBrightness: Brightness.dark,
        systemStatusBarContrastEnforced: false,
        systemNavigationBarColor: InkTone.transparent,
        systemNavigationBarDividerColor: InkTone.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: ColoredBox(color: theme.scaffoldBackgroundColor, child: child),
    );
  }
}

ThemeData formTheme(BuildContext context, Color accent) {
  final theme = Theme.of(context);
  final onAccent =
      ThemeData.estimateBrightnessForColor(accent) == Brightness.light
      ? InkTone.forest
      : InkTone.white;
  return theme.copyWith(
    colorScheme: theme.colorScheme.copyWith(
      primary: accent,
      onPrimary: onAccent,
      secondary: accent,
      primaryContainer: accent,
    ),
    iconTheme: theme.iconTheme.copyWith(color: accent),
    inputDecorationTheme: theme.inputDecorationTheme.copyWith(
      focusedBorder: _inputBorder(accent, Lines.strong),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: accent,
      selectionHandleColor: accent,
      selectionColor: accent.withValues(alpha: Alpha.tint),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: (theme.filledButtonTheme.style ?? const ButtonStyle()).copyWith(
        backgroundColor: WidgetStatePropertyAll(accent),
        foregroundColor: WidgetStatePropertyAll(onAccent),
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

ThemeData cartTheme(BuildContext context, [Color accent = InkTone.lime]) {
  final theme = formTheme(context, accent);
  final ink = theme.colorScheme.onSurface;
  return theme.copyWith(
    colorScheme: theme.colorScheme.copyWith(onPrimary: InkTone.forest),
    iconTheme: theme.iconTheme.copyWith(color: ink),
    listTileTheme: theme.listTileTheme.copyWith(iconColor: ink),
    textButtonTheme: TextButtonThemeData(
      style: _silentButton.merge(TextButton.styleFrom(foregroundColor: ink)),
    ),
    inputDecorationTheme: theme.inputDecorationTheme.copyWith(
      filled: true,
      fillColor: InkTone.canvas,
      labelStyle: Type.input.copyWith(color: ink),
      hintStyle: Type.input.copyWith(color: InkTone.muted),
      prefixIconColor: ink,
    ),
  );
}
