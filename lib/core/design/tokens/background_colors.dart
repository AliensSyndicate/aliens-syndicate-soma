import 'package:flutter/painting.dart';

import 'palette_colors.dart';

/// Fundos da interface clara (fundo cinza, cards brancos); painéis de vidro flutuantes usam [Glass].
abstract final class BackgroundColors {
  static const Color screen = PaletteColors.canvas;
  static const Color grouped = PaletteColors.canvas;
  static const Color surface = PaletteColors.white;
  static const Color surfaceMuted = PaletteColors.surfaceMutedLight;
  static const Color sheet = PaletteColors.white;
  static const Color input = PaletteColors.white;
  static const Color brand = PaletteColors.brand500;
  static const Color brandDeep = PaletteColors.brand800;
  static const Color brandSoft = PaletteColors.limeSoft;
  static const Color chip = PaletteColors.white;
  static const Color chipSelected = PaletteColors.brand500;
  static const Color mapFallback = PaletteColors.canvas;
  static const Color disabled = PaletteColors.gray200;
  static const Color googleButton = PaletteColors.white;
  static const Color appleButton = PaletteColors.black;
  static const Color successSoft = PaletteColors.green50;
  static const Color warningSoft = PaletteColors.amber50;
  static const Color unread = PaletteColors.brand50;
  static const Color snackbar = PaletteColors.inkPrimary;
}
