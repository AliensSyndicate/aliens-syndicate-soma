import 'package:flutter/material.dart';

import '../foundation.dart';

class Seal extends StatelessWidget {
  final String label;
  final Color color;
  const Seal(this.label, this.color, {super.key});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.16),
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
