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
    this.color = InkTone.lime,
    this.highlighted = false,
    this.pending = false,
  });

  @override
  Widget build(BuildContext context) {
    final checkColor =
        ThemeData.estimateBrightnessForColor(color) == Brightness.light
        ? InkTone.forest
        : InkTone.white;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected
            ? color
            : pending
            ? context.accentSoft
            : null,
        border: selected
            ? null
            : Border.all(
                color: highlighted ? context.forest : context.elementSecondary,
                width: Lines.strong,
              ),
      ),
      child: selected
          ? Mark(Symbols.check, color: checkColor, size: 16)
          : null,
    );
  }
}

/// Indicador de seleção circular duplo para modais de múltipla escolha.
class RadioCircle extends StatelessWidget {
  final bool selected;
  const RadioCircle({super.key, required this.selected});

  @override
  Widget build(BuildContext context) {
    final accent = context.forest;
    return AnimatedContainer(
      duration: Motion.quick,
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? accent : context.inputEdge,
          width: selected ? Lines.strong : Lines.focus,
        ),
      ),
      child: selected
          ? Center(
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
              ),
            )
          : null,
    );
  }
}

/// Card limpo sem bordas (estilo Wise).
class DashedCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  final EdgeInsets padding;
  const DashedCard({
    super.key,
    required this.child,
    this.onTap,
    this.color,
    this.padding = Pad.panel,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: color ?? context.surface,
    borderRadius: Corners.panel,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      enableFeedback: false,
      child: Padding(padding: padding, child: child),
    ),
  );
}

/// Container de lista agrupada (borda fina e divisórias horizontais entre itens).
class ListCard extends StatelessWidget {
  final List<Widget> children;
  const ListCard(this.children, {super.key});

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.base,
        borderRadius: Corners.card,
        border: Border.all(
          color: context.elementSecondary,
          width: Lines.thin,
        ),
      ),
      child: ClipRRect(
        borderRadius: Corners.card,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, child) in children.indexed) ...[
              if (i > 0)
                Divider(
                  height: Lines.thin,
                  thickness: Lines.thin,
                  color: context.elementSecondary,
                ),
              child,
            ],
          ],
        ),
      ),
    );
  }
}

/// Linha de lista usada dentro de [ListCard] ou container agrupado equivalente.
class RowCard extends StatelessWidget {
  final bool first, last;
  final VoidCallback? onTap;
  final Widget child;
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
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: InkWell(
      enableFeedback: false,
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: Gap.l,
          vertical: plain ? Gap.s : Gap.m + Gap.xxs,
        ),
        child: child,
      ),
    ),
  );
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
      backgroundColor: context.elementSecondary,
      color: context.accent,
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

/// Separador pontilhado, usado em resumos estilo cupom.
class DashedLine extends StatelessWidget {
  const DashedLine({super.key});
  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(double.infinity, Lines.thin),
    painter: _Dashes(context.elementSecondary),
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

/// Espaçamento vertical discreto sem linha divisória.
class HairlineDivider extends StatelessWidget {
  const HairlineDivider({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox(height: Gap.xs);
}
