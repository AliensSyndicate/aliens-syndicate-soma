import 'package:flutter/painting.dart';

/// Frosted glass: a light translucent tint and a soft sheen over a background
/// blur, so the content behind stays visible (no edges).
abstract final class Glass {
  /// Blur strength behind floating panels: frosted enough to read the panel
  /// over the map, while the shapes behind stay recognisable.
  static const double blur = 9;

  /// Base tint of a floating panel. Light, so the map shows through.
  static const Color tint = Color(0x3315161B);

  /// Denser tint for sheets and dialogs, where body text must stay readable.
  static const Color sheetTint = Color(0x6615161B);

  /// Light sheen: brighter at the top-left, fading out towards the bottom-right.
  static const LinearGradient fill = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[Color(0x29FFFFFF), Color(0x08FFFFFF)],
  );

  /// Fill of the selected item inside a glass control (segment, chip).
  static const Color selected = Color(0x33FFFFFF);

  /// Standard secondary glass tint used to highlight elements placed over
  /// [tint] or [sheetTint] (search inputs, active nav button, inset surfaces).
  static const Color secondary = Color(0x4D15161B);

  /// Alias of [secondary] for the active button inside the floating glass
  /// navigation bar.
  static const Color navSelected = secondary;
}
