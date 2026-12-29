import 'package:flutter/material.dart';

abstract final class InkTone {
  static const transparent = Colors.transparent,
      // Superfícies claras (tema único Wise)
      canvas = Color(
        0xFFFFFFFF,
      ),
      white = Color(0xFFFFFFFF),
      panel = Color(0xFFF6F6F6),
      surfaceAlt = Color(0xFFF4F3F0),
      border = Color(0xFFE1E1E1),
      inputEdge = Color(0xFF7D8278),
      inputArrow = Color(0xFF5A5F55),
      text = Color(0xFF0E0F0C),
      muted = Color(0xFF5A5F55),
      navInactive = Color(0xFF8D8D8C),
      // Identidade verde-lima / floresta / esmeralda (Wise + MongoDB)
      splash = Color(
        0xFF9FE870,
      ),
      lime = Color(0xFF9FE870),
      limeSoft = Color(0xFFE7F6DD),
      neonLime = Color(0xFFBBFA00),
      forest = Color(0xFF163300),
      blueInk = Color(0xFF002936),
      emerald = Color(0xFF009C7C),
      midGreen = Color(0xFF00C077),
      // Cores originais por aba do menu principal (idênticas aos SVGs)
      menuYellow = Color(
        0xFFFDCE29,
      ),
      menuBlue = Color(0xFF49B7FB),
      menuGreen = Color(0xFF6ADD2F),
      menuRed = Color(0xFFFC544F),
      menuOrange = Color(0xFFFD8F20),
      menuLilac = Color(0xFFAF82F9),
      // Destaques e suporte semântico
      green = Color(
        0xFF007D5E,
      ),
      tealSoft = Color(0xFFE7FBFD),
      cloudBlue = Color(0xFFE7FBFD),
      blue = Color(0xFF006566),
      blueSoft = Color(0xFF9FE870),
      deepBlue = Color(0xFF004F50),
      purple = Color(0xFF006566),
      lilac = Color(0xFF163300),
      red = Color(0xFFD9383A),
      yellow = Color(0xFFFFC800),
      orange = Color(0xFFE87A00),
      buttonShade = Color(0x00000000),
      scrim = Color(0x73000000),
      movementScrim = Color(0x99000000);
}

extension Palette on BuildContext {
  Color get ink => InkTone.text;
  Color get surface => InkTone.panel;
  Color get surfaceAlt => InkTone.surfaceAlt;
  Color get base => InkTone.canvas;
  Color get secondary => InkTone.muted;
  Color get elementSecondary => InkTone.border;
  Color get inputEdge => InkTone.inputEdge;
  Color get error => InkTone.red;
  Color get success => InkTone.green;
  Color get warning => InkTone.yellow;
  Color get accent => InkTone.lime;
  Color get accentSoft => InkTone.limeSoft;
  Color get forest => InkTone.forest;
  Color get onAccent => InkTone.forest;
  Color get tealSurface => InkTone.tealSoft;
  Color get tealAccent => InkTone.blue;
  Color get onTeal => InkTone.white;
  Color get promoCard => InkTone.forest;

  Color fillOf(Color color) => color;
}
