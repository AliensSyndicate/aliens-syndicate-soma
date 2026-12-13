import 'package:flutter/painting.dart';

import 'font_families.dart';
import 'font_sizes.dart';
import 'font_weights.dart';
import 'line_heights.dart';
import 'text_colors.dart';

/// Composed typography built only from the typographic tokens.
abstract final class TextStyles {
  static const TextStyle display = TextStyle(
    fontFamily: FontFamilies.primary,
    fontSize: FontSizes.display,
    fontWeight: FontWeights.bold,
    height: LineHeights.tight,
    color: TextColors.primary,
  );
  static const TextStyle headline = TextStyle(
    fontFamily: FontFamilies.primary,
    fontSize: FontSizes.headline,
    fontWeight: FontWeights.bold,
    height: LineHeights.tight,
    color: TextColors.primary,
  );
  static const TextStyle title = TextStyle(
    fontFamily: FontFamilies.primary,
    fontSize: FontSizes.title,
    fontWeight: FontWeights.semibold,
    height: LineHeights.normal,
    color: TextColors.primary,
  );
  static const TextStyle subtitle = TextStyle(
    fontFamily: FontFamilies.primary,
    fontSize: FontSizes.subtitle,
    fontWeight: FontWeights.semibold,
    height: LineHeights.normal,
    color: TextColors.primary,
  );
  static const TextStyle body = TextStyle(
    fontFamily: FontFamilies.primary,
    fontSize: FontSizes.body,
    fontWeight: FontWeights.regular,
    height: LineHeights.relaxed,
    color: TextColors.primary,
  );
  static const TextStyle bodyStrong = TextStyle(
    fontFamily: FontFamilies.primary,
    fontSize: FontSizes.body,
    fontWeight: FontWeights.semibold,
    height: LineHeights.normal,
    color: TextColors.primary,
  );
  static const TextStyle bodySecondary = TextStyle(
    fontFamily: FontFamilies.primary,
    fontSize: FontSizes.body,
    fontWeight: FontWeights.regular,
    height: LineHeights.relaxed,
    color: TextColors.secondary,
  );
  static const TextStyle footnote = TextStyle(
    fontFamily: FontFamilies.primary,
    fontSize: FontSizes.footnote,
    fontWeight: FontWeights.regular,
    height: LineHeights.normal,
    color: TextColors.secondary,
  );
  static const TextStyle caption = TextStyle(
    fontFamily: FontFamilies.primary,
    fontSize: FontSizes.caption,
    fontWeight: FontWeights.medium,
    height: LineHeights.normal,
    color: TextColors.tertiary,
  );
  static const TextStyle micro = TextStyle(
    fontFamily: FontFamilies.primary,
    fontSize: FontSizes.micro,
    fontWeight: FontWeights.semibold,
    height: LineHeights.tight,
    color: TextColors.secondary,
  );
  static const TextStyle button = TextStyle(
    fontFamily: FontFamilies.primary,
    fontSize: FontSizes.bodyLarge,
    fontWeight: FontWeights.semibold,
    height: LineHeights.tight,
  );
  static const TextStyle sectionHeader = TextStyle(
    fontFamily: FontFamilies.primary,
    fontSize: FontSizes.footnote,
    fontWeight: FontWeights.semibold,
    height: LineHeights.normal,
    color: TextColors.tertiary,
  );
  static const TextStyle inviteCode = TextStyle(
    fontFamily: FontFamilies.numeric,
    fontSize: FontSizes.inviteCode,
    fontWeight: FontWeights.bold,
    height: LineHeights.tight,
    color: TextColors.primary,
  );
  static const TextStyle countdown = TextStyle(
    fontFamily: FontFamilies.numeric,
    fontSize: FontSizes.countdown,
    fontWeight: FontWeights.heavy,
    height: LineHeights.tight,
    color: TextColors.inverse,
  );
}
