import 'package:flutter/material.dart';

import 'spacing.dart';

abstract final class Pad {
  static const navigation = EdgeInsets.fromLTRB(Gap.l, Gap.s, Gap.l, Gap.l),
      none = EdgeInsets.zero,
      calendar = EdgeInsets.fromLTRB(Gap.m, Gap.s, Gap.m, Gap.m),
      page = EdgeInsets.symmetric(horizontal: Gap.l, vertical: Gap.s),
      panel = EdgeInsets.all(Gap.l),
      tile = EdgeInsets.symmetric(vertical: Gap.s),
      compact = EdgeInsets.all(Gap.xs);
}
