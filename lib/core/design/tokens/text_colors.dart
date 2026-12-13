import 'package:flutter/painting.dart';

import 'palette_colors.dart';

abstract final class TextColors {
  static const Color primary = PaletteColors.night100;
  static const Color secondary = PaletteColors.night200;
  static const Color tertiary = PaletteColors.night300;
  static const Color inverse = PaletteColors.white;
  static const Color brand = PaletteColors.brand500;
  static const Color link = PaletteColors.brand500;
  static const Color danger = PaletteColors.red500;
  static const Color success = PaletteColors.green500;
  static const Color warning = PaletteColors.amber500;
  static const Color disabled = PaletteColors.night600;

  /// Dark ink for text placed on lime fills.
  static const Color onBrand = PaletteColors.brand800;
  static const Color appleButton = PaletteColors.white;
  static const Color googleButton = PaletteColors.night950;
}
