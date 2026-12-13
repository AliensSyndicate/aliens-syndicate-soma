import 'package:flutter/painting.dart';

import 'palette_colors.dart';

abstract final class TextColors {
  static const Color primary = PaletteColors.gray900;
  static const Color secondary = PaletteColors.gray700;
  static const Color tertiary = PaletteColors.gray500;
  static const Color inverse = PaletteColors.white;
  static const Color brand = PaletteColors.brandInk;
  static const Color link = PaletteColors.brandInk;
  static const Color danger = PaletteColors.red500;
  static const Color success = PaletteColors.green500;
  static const Color warning = PaletteColors.amber500;
  static const Color disabled = PaletteColors.gray300;
  static const Color onBrand = PaletteColors.brand800;
  static const Color onBrandMuted = PaletteColors.brandInk;
  static const Color appleButton = PaletteColors.white;
  static const Color googleButton = PaletteColors.gray900;
}
