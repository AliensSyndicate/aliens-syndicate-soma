import 'package:flutter/painting.dart';

/// Paleta bruta da marca e neutros; telas devem usar apenas tokens semânticos.
abstract final class PaletteColors {
  // Paleta oficial do protótipo eSpin: lima #D9E732, oliva #A7B223, musgo #575D0F e grafite #2F302F.
  static const Color brand50 = Color(0xFFF6F9D2);
  static const Color brand100 = Color(0xFFEDF3A4);
  static const Color brand300 = Color(0xFFC0CE2A);
  static const Color brand500 = Color(0xFFD9E732);
  static const Color brand600 = Color(0xFFA7B223);
  static const Color brand700 = Color(0xFF575D0F);
  static const Color brand800 = Color(0xFF2F302F);
  static const Color limeSoft = Color(0x33D9E732);

  static const Color white = Color(0xFFFFFFFF);
  static const Color canvas = Color(0xFFF2F2F2);
  static const Color surfaceMutedLight = Color(0xFFE9E9E9);
  static const Color inkPrimary = Color(0xFF2F302F);
  static const Color inkSecondary = Color(0xFF6E6E6E);
  static const Color inkTertiary = Color(0xFF9A9A9A);
  static const Color inkDisabled = Color(0xFFC2C2C2);

  static const Color night950 = Color(0xFF0F0E13);
  static const Color night900 = Color(0xFF0C0D10);
  static const Color night850 = Color(0xFF111216);
  static const Color night800 = Color(0xFF17181D);
  static const Color night700 = Color(0xFF1E1F25);
  static const Color night600 = Color(0xFF2A2C33);
  static const Color night400 = Color(0xFF6E727B);
  static const Color night200 = Color(0xFFC9CCD3);
  static const Color night300 = Color(0xFF9A9EA6);
  static const Color night100 = Color(0xFFF2F4F0);

  static const Color redSoft = Color(0x33E5484D);
  static const Color greenSoft = Color(0x2622B573);
  static const Color amberSoft = Color(0x26F5A524);
  static const Color black = Color(0xFF000000);
  static const Color gray50 = Color(0xFFF7F7F9);
  static const Color gray100 = Color(0xFFEFEFF3);
  static const Color gray200 = Color(0xFFE2E2E8);
  static const Color gray300 = Color(0xFFC9C9D2);
  static const Color gray500 = Color(0xFF8A8A96);
  static const Color gray700 = Color(0xFF55555F);
  static const Color gray900 = Color(0xFF1C1C21);

  static const Color green500 = Color(0xFF22B573);
  static const Color green50 = Color(0xFFE6F7EF);
  static const Color amber500 = Color(0xFFF5A524);
  static const Color amber50 = Color(0xFFFFF5E3);
  static const Color red500 = Color(0xFFE5484D);
  static const Color red600 = Color(0xFFCC2F35);
  static const Color red50 = Color(0xFFFDECEC);
  static const Color blue500 = Color(0xFF2F80ED);
  static const Color gold500 = Color(0xFFD4A017);
  static const Color silver500 = Color(0xFF9AA3AE);
  static const Color platinum500 = Color(0xFF4C5A6B);

  static const List<Color> avatarPalette = <Color>[
    Color(0xFF8037F0),
    Color(0xFF2F80ED),
    Color(0xFF22B573),
    Color(0xFFF5A524),
    Color(0xFFE5484D),
    Color(0xFF0FB5BA),
    Color(0xFFD946EF),
    Color(0xFF6366F1),
  ];
}
