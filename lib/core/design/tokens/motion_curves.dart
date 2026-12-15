import 'package:flutter/animation.dart';

abstract final class MotionCurves {
  static const Curve standard = Curves.easeInOutCubic;
  static const Curve enter = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;
  static const Curve emphasized = Curves.easeOutBack;
  static const Curve linear = Curves.linear;
  static const Curve spring = Cubic(0.34, 1.56, 0.64, 1.0);
  static const Curve springSnappy = Cubic(0.34, 1.4, 0.64, 1.0);
  static const Curve springSoft = Cubic(0.22, 1.24, 0.36, 1.0);
}
