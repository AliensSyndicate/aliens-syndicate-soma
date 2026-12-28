import 'package:flutter/material.dart';

abstract final class InkTone {
  static const transparent = Colors.transparent,
      canvas = Color(0xFF1A1A1A),
      white = Color(0xFFFFFFFF),
      panel = Color(0xFF262626),
      border = Color(0xFF3A3A3A),
      inputArrow = Color(0xFF808080),
      splash = Color(0xFF49C0F8),
      blueInk = Color(0xFF131F28),
      cloudBlue = Color(0xFF40AADE),
      buttonShade = Color(0x40000000),
      text = Color(0xFFF5F5F5),
      muted = Color(0xFFB0B0B0),
      lime = Color(0xFFDFFF88),
      green = Color(0xFF93D333),
      blue = Color(0xFF49C0F8),
      blueSoft = Color(0xBF49C0F8),
      deepBlue = Color(0xFF3A8FC8),
      purple = Color(0xFF9069CD),
      lilac = Color(0xFFCE82FF),
      red = Color(0xFFEE5555),
      yellow = Color(0xFFFFC800),
      orange = Color(0xFFFF9600),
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

  /// Fundo para uma cor de status: o verde vira azul, só nos fundos.
  Color fillOf(Color color) => color == InkTone.green ? InkTone.blue : color;
}
