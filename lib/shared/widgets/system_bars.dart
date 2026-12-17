import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Estiliza as barras do sistema para tema claro (ícones escuros), com cor sólida ou transparente.
class SystemBars extends StatelessWidget {
  const SystemBars({super.key, required Color this.color, required this.child})
    : transparent = false;

  const SystemBars.transparent({super.key, required this.child})
    : color = null,
      transparent = true;

  final Color? color;
  final bool transparent;
  final Widget child;

  static SystemUiOverlayStyle styleFor(Color color) {
    final bool isDark =
        ThemeData.estimateBrightnessForColor(color) == Brightness.dark;
    final Brightness iconBrightness =
        isDark ? Brightness.light : Brightness.dark;
    final Brightness iosStatusBarBrightness =
        isDark ? Brightness.dark : Brightness.light;
    return SystemUiOverlayStyle(
      statusBarColor: color,
      statusBarIconBrightness: iconBrightness,
      statusBarBrightness: iosStatusBarBrightness,
      systemNavigationBarColor: color,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: iconBrightness,
      systemNavigationBarContrastEnforced: false,
    );
  }

  static const SystemUiOverlayStyle transparentStyle = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarContrastEnforced: false,
  );

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: transparent ? transparentStyle : styleFor(color!),
    child: child,
  );
}
