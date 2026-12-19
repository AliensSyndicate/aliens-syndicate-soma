import 'package:flutter/material.dart';

abstract final class InkTone {
  static const transparent = Colors.transparent,
      lime = Color(0xFFDFFF88),
      black = Color(0xff171717),
      white = Colors.white;
  static const canvas = Color(0xfff4f5f3),
      night = Color(0xff101010),
      coal = Color(0xff212121);
  static const muted = Color(0xff636560),
      pale = Color(0xffbebfbb),
      error = Color(0xffaf2f2f),
      pink = Color(0xffffaaa7),
      success = Color(0xff236648),
      attention = Color(0xff875700),
      amber = Color(0xffffcf63),
      info = Color(0xff335e90),
      disabled = Color(0xff909090);
}

extension Palette on BuildContext {
  bool get dark => Theme.of(this).brightness == Brightness.dark;
  Color get ink => dark ? InkTone.white : InkTone.black;
  Color get surface => dark ? InkTone.coal : InkTone.white;
  Color get base => dark ? InkTone.night : InkTone.canvas;
  Color get secondary => dark ? InkTone.pale : InkTone.muted;
  Color get error => dark ? InkTone.pink : InkTone.error;
  Color get success => dark ? InkTone.lime : InkTone.success;
  Color get warning => dark ? InkTone.amber : InkTone.attention;
}
