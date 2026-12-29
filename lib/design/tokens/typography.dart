import 'package:flutter/material.dart';

import 'font_sizes.dart';
import 'font_weights.dart';

abstract final class Type {
  static const family = 'Inter';
  static TextStyle error(Color color) => TextStyle(color: color);
  static const small = TextStyle(
        fontSize: TypeSize.small,
        fontWeight: Weight.medium,
      ),
      input = TextStyle(fontSize: TypeSize.lead, fontWeight: Weight.regular),
      body = TextStyle(
        fontSize: TypeSize.body,
        fontWeight: Weight.regular,
        height: 1.35,
      ),
      lead = TextStyle(
        fontSize: TypeSize.lead,
        fontWeight: Weight.bold,
        letterSpacing: -.2,
      ),
      heading = TextStyle(
        fontSize: TypeSize.heading,
        fontWeight: Weight.bold,
        letterSpacing: -.5,
      ),
      title = TextStyle(
        fontSize: TypeSize.title,
        fontWeight: Weight.bold,
        letterSpacing: -.7,
      ),
      large = TextStyle(
        fontSize: TypeSize.large,
        fontWeight: Weight.bold,
        letterSpacing: -.8,
      ),
      hero = TextStyle(
        fontSize: TypeSize.hero,
        height: 1.05,
        fontWeight: Weight.bold,
        letterSpacing: -1.1,
      ),
      itemLabel = TextStyle(
        fontSize: TypeSize.small,
        fontWeight: Weight.medium,
      ),
      digits = TextStyle(fontFeatures: [FontFeature.tabularFigures()]);
}
