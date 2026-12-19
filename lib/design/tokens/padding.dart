import 'package:flutter/material.dart';

import 'spacing.dart';

abstract final class Pad {
  static const navigation = EdgeInsets.fromLTRB(Gap.l, Gap.s, Gap.l, Gap.l),
      sheetHeader = EdgeInsets.fromLTRB(Gap.xs, Gap.s, Gap.l, 0),
      sheetBody = EdgeInsets.fromLTRB(Gap.l, Gap.m, Gap.l, Gap.l),
      input = EdgeInsets.symmetric(horizontal: Gap.l, vertical: Gap.m),
      buttonEdge = EdgeInsets.only(bottom: Gap.xs),
      none = EdgeInsets.zero,
      calendar = EdgeInsets.fromLTRB(Gap.m, Gap.s, Gap.m, Gap.m),
      page = EdgeInsets.symmetric(horizontal: Gap.l, vertical: Gap.s),
      panel = EdgeInsets.all(Gap.l),
      tile = EdgeInsets.symmetric(vertical: Gap.s),
      compact = EdgeInsets.all(Gap.xs);
}
