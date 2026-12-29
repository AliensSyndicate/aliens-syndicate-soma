import 'package:flutter/material.dart';

import '../foundation.dart';

const _sealPadV = Gap.xs;
const _sealPadH = Gap.s;

double _sealHeight(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(TypeSize.mini) + _sealPadV * 2;

class IconSeal extends StatelessWidget {
  final Glyph glyph;
  final Color color;
  final String label;
  const IconSeal(this.glyph, this.color, this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    final size = _sealHeight(context);
    return Semantics(
      label: label,
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Mark(glyph, color: color, size: Dim.sealIcon),
          ),
        ),
      ),
    );
  }
}

class Seal extends StatelessWidget {
  final String label;
  final Color color;
  final Glyph? glyph;
  final String? semanticLabel;
  const Seal(
    this.label,
    this.color, {
    super.key,
    this.glyph,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: Corners.pill,
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: _sealPadH,
        vertical: _sealPadV,
      ),
      child: _content(context),
    ),
  );

  Widget _content(BuildContext context) {
    final text = Text(
      label,
      style: Type.small.copyWith(
        fontSize: TypeSize.mini,
        height: 1,
        color: color,
        fontWeight: Weight.semibold,
      ),
    );
    if (glyph == null) return text;
    final lineHeight = MediaQuery.textScalerOf(context).scale(TypeSize.mini);
    return Semantics(
      label: semanticLabel ?? label,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: Gap.xs,
        children: [
          SizedBox.square(
            dimension: lineHeight,
            child: Center(
              child: OverflowBox(
                maxWidth: Dim.sealIcon,
                maxHeight: Dim.sealIcon,
                child: Mark(glyph!, color: color, size: Dim.sealIcon),
              ),
            ),
          ),
          Flexible(child: text),
        ],
      ),
    );
  }
}
