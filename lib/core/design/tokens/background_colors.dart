import 'dart:math' as math;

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

  /// Gradiente padrão de superfícies com fundo na cor primária (mesmo estilo do botão criar Rastro).
  static const Gradient brandGradient = SweepGradient(
    transform: GradientRotation(-math.pi * 0.75),
    colors: <Color>[
      Color(0xFFF4FFDF),
      brand,
      Color(0xFFC5FA78),
      Color(0xFF7FA95E),
      brand,
      Color(0xFFF4FFDF),
    ],
    stops: <double>[0.0, 0.22, 0.48, 0.72, 0.88, 1.0],
  );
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
