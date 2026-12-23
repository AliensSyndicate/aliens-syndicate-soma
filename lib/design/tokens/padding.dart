import 'package:flutter/material.dart';

import 'spacing.dart';

abstract final class Pad {
  static const heading = EdgeInsets.symmetric(horizontal: Gap.s);
  static const listItem = EdgeInsets.only(bottom: Gap.m);
  static const hero = EdgeInsets.fromLTRB(Gap.l, Gap.wide, Gap.l, Gap.s);
  static const navigation = EdgeInsets.fromLTRB(Gap.l, Gap.s, Gap.l, Gap.xs),
      sheetHeader = EdgeInsets.fromLTRB(Gap.xs, Gap.s, Gap.l, 0),
      sheetBody = EdgeInsets.fromLTRB(Gap.l, Gap.m, Gap.l, Gap.m),
      sheetTop = EdgeInsets.fromLTRB(Gap.l, Gap.m, Gap.l, 0),
      sheetMargin = EdgeInsets.fromLTRB(Gap.s, 0, Gap.s, Gap.s),
      input = EdgeInsets.symmetric(horizontal: Gap.l, vertical: Gap.m),
      buttonEdge = EdgeInsets.only(bottom: Gap.xs),
      none = EdgeInsets.zero,
      calendar = EdgeInsets.fromLTRB(Gap.m, Gap.s, Gap.m, Gap.m),
      calendarPill = EdgeInsets.fromLTRB(Gap.xs, Gap.s / 2, Gap.xs, 0),
      page = EdgeInsets.symmetric(horizontal: Gap.l, vertical: Gap.s),
      panel = EdgeInsets.all(Gap.l),
      tile = EdgeInsets.symmetric(horizontal: Gap.m, vertical: Gap.m),
      compact = EdgeInsets.all(Gap.xs),
      // Deixa a moldura da nota acima dos botões da câmera.
      frame = EdgeInsets.fromLTRB(
        Gap.wide,
        Gap.m,
        Gap.wide,
        Gap.huge * 2,
      ),
      menu = EdgeInsets.all(8);
}
