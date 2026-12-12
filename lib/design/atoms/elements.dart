import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../ui.dart';

class Mark extends StatelessWidget {
  final Glyph glyph;
  final Color? color;
  final double size;
  const Mark(this.glyph, {super.key, this.color, this.size = Dim.icon});
  @override
  Widget build(BuildContext context) => HugeIcon(
    icon: glyph,
    color: color ?? IconTheme.of(context).color ?? context.ink,
    size: size,
    strokeWidth: Lines.icon,
  );
}

Widget action(String label, Glyph glyph, VoidCallback? onTap) =>
    IconButton(tooltip: label, onPressed: onTap, icon: Mark(glyph));
Widget label(BuildContext context, String value) =>
    Text(value, style: Type.body.copyWith(color: context.secondary));
Widget digits(String value, {TextStyle style = Type.lead, Color? color}) =>
    Align(
      alignment: Alignment.centerLeft,
      widthFactor: 1,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          value,
          style: style.merge(Type.digits).copyWith(color: color),
        ),
      ),
    );
Widget panel(
  BuildContext context,
  List<Widget> children, {
  Color? color,
  EdgeInsets padding = Pad.panel,
}) => Container(
  width: double.infinity,
  padding: padding,
  decoration: BoxDecoration(
    color: color ?? context.surface,
    borderRadius: Corners.panel,
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    spacing: Gap.s,
    children: children,
  ),
);
Widget heading(String title, [Widget? trailing]) => Row(
  children: [
    Expanded(child: Text(title, style: Type.lead)),
    ?trailing,
  ],
);
Widget pair(String title, String value, {Color? color}) => Row(
  spacing: Gap.s,
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  children: [
    Flexible(child: Text(title)),
    Flexible(child: digits(value, color: color)),
  ],
);
Widget primary(String title, VoidCallback? onTap, {Glyph? glyph}) =>
    FilledButton(
      onPressed: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: Gap.s,
        children: [
          if (glyph != null) Mark(glyph, color: InkTone.black),
          Flexible(child: Text(title)),
        ],
      ),
    );
void message(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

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
