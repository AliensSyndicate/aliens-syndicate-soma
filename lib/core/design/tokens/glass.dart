import 'package:flutter/painting.dart';

abstract final class Glass {
  static const double blur = 9;

  /// Tonalidade base leve para painéis flutuantes sobre o mapa.
  static const Color tint = Color(0x3315161B);

  /// Tonalidade mais densa para sheets e diálogos, preservando a leitura do texto.
  static const Color sheetTint = Color(0x6615161B);

  static const LinearGradient fill = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[Color(0x29FFFFFF), Color(0x08FFFFFF)],
  );

  static const Color selected = Color(0x33FFFFFF);

  /// Tonalidade secundária para elementos sobre [tint] ou [sheetTint].
  static const Color secondary = Color(0x4D15161B);

  static const Color navSelected = secondary;
}
