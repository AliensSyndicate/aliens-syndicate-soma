import 'package:flutter/painting.dart';

abstract final class Radii {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double pill = 999;
  static const double marker = 24;
  static const double edgeMarker = 14;

  /// Raios concêntricos da barra de navegação e seus botões
  /// (externo = interno + padding da barra).
  static const double navBar = 28;
  static const double navButton = 22;

  static const BorderRadius card = BorderRadius.all(Radius.circular(md));
  static const BorderRadius button = BorderRadius.all(Radius.circular(pill));
  static const BorderRadius input = BorderRadius.all(Radius.circular(md));
  static const BorderRadius chip = BorderRadius.all(Radius.circular(pill));
  static const BorderRadius dialog = BorderRadius.all(Radius.circular(lg));

  /// Sheets flutuantes: arredondados nos quatro cantos.
  static const BorderRadius sheet = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius sheetTop = BorderRadius.vertical(
    top: Radius.circular(xl),
  );
  static const BorderRadius handle = BorderRadius.all(Radius.circular(pill));
  static const BorderRadius badge = BorderRadius.all(Radius.circular(xs));
  static const BorderRadius battery = BorderRadius.all(Radius.circular(3));
  static const BorderRadius segmented = BorderRadius.all(Radius.circular(pill));
}
