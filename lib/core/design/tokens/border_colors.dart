import 'package:flutter/painting.dart';

import 'palette_colors.dart';

abstract final class BorderColors {
  static const Color divider = Color(0x14FFFFFF);
  static const Color subtle = Color(0x1FFFFFFF);
  static const Color strong = Color(0x40FFFFFF);
  static const Color focus = PaletteColors.brand500;
  static const Color error = PaletteColors.red500;
  static const Color avatarRing = PaletteColors.night950;
  static const Color avatarSelectedRing = PaletteColors.brand500;
  static const Color markerOutline = PaletteColors.white;

  /// Pin frame, tip and side arrow: green while the member shares location,
  /// red while sharing is paused.
  static const Color markerSharing = PaletteColors.green500;
  static const Color markerPaused = PaletteColors.red500;
  static const Color mapPlace = PaletteColors.brand500;
  static const Color googleButton = PaletteColors.gray300;
}
