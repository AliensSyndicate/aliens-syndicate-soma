import 'package:flutter/painting.dart';

import 'palette_colors.dart';

abstract final class Glass {
  static const double blur = 14;

  /// Vidro prateado fosco altamente translúcido (13% prata frio para deixar o fundo desfocado visível).
  static const Color tint = Color(0x21C8CCD2);

  /// Mantém o mesmo vidro de [tint] em sheets, diálogos e cards flutuantes.
  static const Color sheetTint = tint;

  static const LinearGradient fill = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[
      Color(0x1AFFFFFF),
      Color(0x089EA4AE),
      Color(0x12FFFFFF),
    ],
  );

  static const Color selected = Color(0xCCFFFFFF);

  /// Tonalidade secundária neutra para elementos internos sobre [tint] ou [sheetTint].
  static const Color secondary = Color(0x1A000000);

  static const Color navSelected = PaletteColors.brand500;
}
