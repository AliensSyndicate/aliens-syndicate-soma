import 'package:flutter/material.dart';

abstract final class Corners {
  static final small = BorderRadius.circular(8),
      field = BorderRadius.circular(12),
      card = BorderRadius.circular(16),
      panel = BorderRadius.circular(24),
      sheet = const BorderRadius.vertical(top: Radius.circular(28)),
      pill = BorderRadius.circular(999);
}
