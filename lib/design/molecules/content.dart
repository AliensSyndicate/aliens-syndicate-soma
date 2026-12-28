import 'dart:math';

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

class SelectionCircle extends StatelessWidget {
  final bool selected, highlighted, pending;
  final Color color;
  const SelectionCircle({
    super.key,
    required this.selected,
    this.color = InkTone.blue,
    this.highlighted = false,
    this.pending = false,
  });

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 200),
    width: 28,
    height: 28,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: selected
          ? color
          : pending
          ? context.ink
          : null,
      border: selected
          ? null
          : Border.all(
              color: highlighted ? context.ink : context.elementSecondary,
              width: Lines.field,
            ),
    ),
    child: selected
        ? const Mark(Symbols.check, color: InkTone.canvas, size: Dim.sealIcon)
        : null,
  );
}

/// Linha de lista que se encosta às vizinhas; a última tem a base grossa.
class RowCard extends StatelessWidget {
  final bool first, last;
  final VoidCallback? onTap;
  final Widget child;
  // A variante simples não tem borda.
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
      padding: EdgeInsets.symmetric(
        horizontal: Gap.xl,
        vertical: plain ? Gap.s : Gap.m,
      ),
      child: child,
    );
    if (plain) {
      return Material(
        type: MaterialType.transparency,
        child: InkWell(enableFeedback: false, onTap: onTap, child: padded),
      );
    }
    final line = BorderSide(color: InkTone.border, width: Lines.field);
    final radius = BorderRadius.vertical(
      top: first ? const Radius.circular(20) : Radius.zero,
      bottom: last ? const Radius.circular(20) : Radius.zero,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: radius,
        border: Border(
          top: first ? line : BorderSide.none,
          left: line,
          right: line,
          bottom: last ? line : BorderSide.none,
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
            child: last
                ? padded
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [padded, const DashedLine()],
                  ),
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

/// Linha de nota fiscal: rótulo à esquerda e valor à direita.
class ReceiptLine extends StatelessWidget {
  final String title, value;
  final Color? color;
  const ReceiptLine(this.title, this.value, {super.key, this.color});
  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      spacing: Gap.s,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(child: Text(title, style: Type.itemLabel)),
        Flexible(
          child: digits(value, style: Type.itemLabel, color: color),
        ),
      ],
    ),
  );
}

/// Separador pontilhado, como o picote de um cupom.
class DashedLine extends StatelessWidget {
  const DashedLine({super.key});
  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(double.infinity, Lines.field),
    painter: const _Dashes(InkTone.border),
  );
}

class _Dashes extends CustomPainter {
  final Color color;
  const _Dashes(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.height;
    for (var x = 0.0; x < size.width; x += Gap.s) {
      canvas.drawLine(
        Offset(x, size.height / 2),
        Offset(min(x + Gap.xs, size.width), size.height / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Dashes old) => old.color != color;
}
