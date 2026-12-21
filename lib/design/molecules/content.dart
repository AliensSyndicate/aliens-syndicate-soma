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

/// Linha de lista que se encosta às vizinhas; a última tem a base grossa.
class RowCard extends StatelessWidget {
  final bool first, last;
  final VoidCallback onTap;
  final Widget child;
  // Sem fundo, borda nem margem lateral: a linha usa a largura da página.
  final bool plain;
  const RowCard({
    super.key,
    required this.first,
    required this.last,
    required this.onTap,
    required this.child,
    this.plain = false,
  });

  @override
  Widget build(BuildContext context) {
    final padded = Padding(
      padding: plain
          ? const EdgeInsets.symmetric(vertical: Gap.s)
          : const EdgeInsets.fromLTRB(Gap.l, Gap.m, Gap.m, Gap.m),
      child: child,
    );
    if (plain) {
      return Material(
        type: MaterialType.transparency,
        child: InkWell(enableFeedback: false, onTap: onTap, child: padded),
      );
    }
    // Linha de borda igual à dos inputs, com a base grossa como nas bandeiras de referência.
    final line = BorderSide(color: InkTone.border, width: Lines.field);
    final radius = BorderRadius.vertical(
      top: first ? Corners.panel.topLeft : Radius.zero,
      bottom: last ? Corners.panel.bottomLeft : Radius.zero,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: radius,
        border: Border(
          top: first ? line : BorderSide.none,
          left: line,
          right: line,
          bottom: last ? BorderSide(color: InkTone.border, width: 4) : line,
        ),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            enableFeedback: false,
            onTap: onTap,
            child: padded,
          ),
        ),
      ),
    );
  }
}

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
