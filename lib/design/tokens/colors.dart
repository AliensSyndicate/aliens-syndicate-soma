import 'package:flutter/material.dart';

abstract final class InkTone {
  static const transparent = Colors.transparent,
      canvas = Color(0xFF131F24),
      panel = Color(0xFF202F36),
      border = Color(0xFF37464F),
      inputArrow = Color(0xFF78909C),
      buttonShade = Color(0x40000000),
      text = Color(0xFFF1F7FB),
      muted = Color(0xFFDCE6EC),
      green = Color(0xFF93D333),
      deepGreen = Color(0xFF79B933),
      blue = Color(0xFF49C0F8),
      blueSoft = Color(0xBF49C0F8),
      deepBlue = Color(0xFF3A8FC8),
      purple = Color(0xFF9069CD),
      lilac = Color(0xFFCE82FF),
      red = Color(0xFFEE5555),
      yellow = Color(0xFFFFC800),
      scrim = Color(0x99000000),
      movementScrim = Color(0xCC000000);
}

extension Palette on BuildContext {
  Color get ink => InkTone.text;
  Color get surface => InkTone.panel;
  Color get base => InkTone.canvas;
  Color get secondary => InkTone.muted;
  Color get elementSecondary => InkTone.border;
  Color get error => InkTone.red;
  Color get success => InkTone.green;
  Color get warning => InkTone.yellow;
}
