import 'package:flutter/painting.dart';

import 'palette_colors.dart';

/// Fundos da interface escura; painéis de vidro flutuantes usam [Glass].
abstract final class BackgroundColors {
  static const Color screen = PaletteColors.night950;
  static const Color grouped = PaletteColors.night950;
  static const Color surface = PaletteColors.night850;
  static const Color surfaceMuted = PaletteColors.night700;
  static const Color sheet = PaletteColors.night800;
  static const Color input = Color(0xFF1B1A1F);
  static const Color brand = PaletteColors.brand500;
  static const Color brandDeep = PaletteColors.brand800;
  static const Color brandSoft = PaletteColors.limeSoft;
  static const Color chip = Color(0x14FFFFFF);
  static const Color chipSelected = PaletteColors.brand500;
  static const Color mapFallback = PaletteColors.night900;
  static const Color disabled = PaletteColors.night600;
  static const Color googleButton = PaletteColors.white;
  static const Color appleButton = PaletteColors.black;
  static const Color successSoft = PaletteColors.greenSoft;
  static const Color warningSoft = PaletteColors.amberSoft;
  static const Color unread = PaletteColors.black;
}
