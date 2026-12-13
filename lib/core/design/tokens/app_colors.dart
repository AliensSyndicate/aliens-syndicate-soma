import 'package:flutter/painting.dart';

import 'palette_colors.dart';

/// Semantic colours shared by several categories (brand, status, overlays).
abstract final class AppColors {
  static const Color primary = PaletteColors.purple500;
  static const Color primaryPressed = PaletteColors.purple600;
  static const Color primaryDark = PaletteColors.purple800;
  static const Color primarySoft = PaletteColors.purple50;
  static const Color primaryMuted = PaletteColors.purple300;
  static const Color onPrimary = PaletteColors.white;

  static const Color success = PaletteColors.green500;
  static const Color successSoft = PaletteColors.green50;
  static const Color warning = PaletteColors.amber500;
  static const Color warningSoft = PaletteColors.amber50;
  static const Color danger = PaletteColors.red500;
  static const Color dangerPressed = PaletteColors.red600;
  static const Color dangerSoft = PaletteColors.red50;
  static const Color info = PaletteColors.blue500;

  static const Color tierFree = PaletteColors.gray500;
  static const Color tierSilver = PaletteColors.silver500;
  static const Color tierGold = PaletteColors.gold500;
  static const Color tierPlatinum = PaletteColors.platinum500;

  static const Color scrim = PaletteColors.black;
  static const Color shadow = PaletteColors.black;
  static const Color mapPlaceFill = PaletteColors.purple500;
  static const Color mapRoute = PaletteColors.purple500;
  static const Color mapAccuracy = PaletteColors.blue500;

  static const List<Color> avatarPalette = PaletteColors.avatarPalette;
}
