import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Styles the status bar and the Android navigation bar with light icons (the
/// interface is dark only). Either painted in the colour of the screen beneath
/// them, or transparent so the content drawn under them shows through.
class SystemBars extends StatelessWidget {
  const SystemBars({super.key, required Color this.color, required this.child})
    : transparent = false;

  /// Transparent bars: the map or content beneath them shows through.
  const SystemBars.transparent({super.key, required this.child})
    : color = null,
      transparent = true;

  /// Screen colour painted behind the bars. Null when [transparent].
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
