import 'package:flutter/painting.dart';

import 'palette_colors.dart';

abstract final class TextColors {
  static const Color primary = PaletteColors.inkPrimary;
  static const Color secondary = PaletteColors.inkSecondary;
  static const Color tertiary = PaletteColors.inkTertiary;
  static const Color inverse = PaletteColors.white;
  static const Color brand = PaletteColors.brand700;
  static const Color link = PaletteColors.brand700;
  static const Color danger = PaletteColors.red500;
  static const Color success = PaletteColors.green500;
  static const Color warning = PaletteColors.amber500;
  static const Color disabled = PaletteColors.inkDisabled;
  static const Color onBrand = PaletteColors.brand800;
  static const Color appleButton = PaletteColors.white;
  static const Color googleButton = PaletteColors.inkPrimary;
}
