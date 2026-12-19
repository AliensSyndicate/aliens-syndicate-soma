import 'package:flutter/material.dart';

import '../foundation.dart';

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

Widget progressPair(
  BuildContext context,
  String name,
  String formatted,
  double fraction,
) => Column(
  spacing: Gap.s,
  children: [
    pair(name, formatted),
    LinearProgressIndicator(
      value: fraction,
      minHeight: Dim.chart,
      borderRadius: Corners.pill,
      backgroundColor: context.base,
      color: context.success,
    ),
  ],
);
