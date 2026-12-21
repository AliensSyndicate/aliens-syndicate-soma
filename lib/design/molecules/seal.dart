import 'package:flutter/material.dart';

import '../foundation.dart';

class IconSeal extends StatelessWidget {
  final Glyph glyph;
  final Color color;
  final String label;
  const IconSeal(this.glyph, this.color, this.label, {super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: context.fillOf(color).withValues(alpha: 0.16),
        shape: BoxShape.circle,
      ),
      child: Padding(
        padding: const EdgeInsets.all(Gap.xs),
        child: Mark(glyph, color: color, size: Dim.sealIcon),
      ),
    ),
  );
}

class Seal extends StatelessWidget {
  final String label;
  final Color color;
  const Seal(this.label, this.color, {super.key});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.fillOf(color).withValues(alpha: 0.16),
      borderRadius: Corners.pill,
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: Gap.s, vertical: 2),
      child: Text(
        label,
        style: Type.small.copyWith(color: color, fontWeight: Weight.bold),
      ),
    ),
  );
}
