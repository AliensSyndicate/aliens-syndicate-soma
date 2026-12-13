import 'package:flutter/widgets.dart';

import 'spacings.dart';

/// Outer margin presets.
abstract final class Margins {
  static const EdgeInsets none = EdgeInsets.zero;
  static const EdgeInsets card =
      EdgeInsets.symmetric(horizontal: Spacings.lg, vertical: Spacings.sm);
  static const EdgeInsets floatingControls = EdgeInsets.symmetric(horizontal: Spacings.md);
  static const EdgeInsets snackBar = EdgeInsets.all(Spacings.lg);
  static const EdgeInsets dialogInset =
      EdgeInsets.symmetric(horizontal: Spacings.xl, vertical: Spacings.xxl);
  static const EdgeInsets mapMarkerLabel = EdgeInsets.only(top: Spacings.xxs);
  static const EdgeInsets bottomAction =
      EdgeInsets.fromLTRB(Spacings.lg, Spacings.sm, Spacings.lg, Spacings.lg);
}
