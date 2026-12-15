import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Estiliza as barras do sistema para tema escuro (ícones claros), com cor sólida ou transparente.
class SystemBars extends StatelessWidget {
  const SystemBars({super.key, required Color this.color, required this.child})
    : transparent = false;

  const SystemBars.transparent({super.key, required this.child})
    : color = null,
      transparent = true;

  final Color? color;
  final bool transparent;
  final Widget child;

  static SystemUiOverlayStyle styleFor(Color color) => SystemUiOverlayStyle(
    statusBarColor: color,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: color,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarContrastEnforced: false,
  );

  static const SystemUiOverlayStyle transparentStyle = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarContrastEnforced: false,
  );

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: transparent ? transparentStyle : styleFor(color!),
    child: child,
  );
}
