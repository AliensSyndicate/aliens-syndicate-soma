import 'package:flutter/painting.dart';

import 'palette_colors.dart';

abstract final class BorderColors {
  static const Color divider = Color(0x14000000);
  static const Color subtle = Color(0x1F000000);
  static const Color strong = Color(0x33000000);
  static const Color focus = PaletteColors.brand700;
  static const Color error = PaletteColors.red500;
  static const Color avatarRing = PaletteColors.white;
  static const Color avatarSelectedRing = PaletteColors.brand500;
  static const Color markerOutline = PaletteColors.white;
  static const Color markerSharing = PaletteColors.green500;
  static const Color markerPaused = PaletteColors.red500;
  static const Color mapPlace = PaletteColors.brand600;
  static const Color googleButton = PaletteColors.gray300;
}
