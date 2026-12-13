import 'package:flutter/widgets.dart';

import 'spacings.dart';

/// Inner padding presets.
abstract final class Paddings {
  static const EdgeInsets none = EdgeInsets.zero;
  static const EdgeInsets screen = EdgeInsets.symmetric(
    horizontal: Spacings.lg,
  );
  static const EdgeInsets screenAll = EdgeInsets.all(Spacings.lg);
  static const EdgeInsets listTile = EdgeInsets.symmetric(
    horizontal: Spacings.lg,
    vertical: Spacings.md,
  );
  static const EdgeInsets card = EdgeInsets.all(Spacings.lg);
  static const EdgeInsets cardCompact = EdgeInsets.all(Spacings.md);
  static const EdgeInsets button = EdgeInsets.symmetric(
    horizontal: Spacings.xl,
    vertical: Spacings.md,
  );
  static const EdgeInsets buttonSmall = EdgeInsets.symmetric(
    horizontal: Spacings.lg,
    vertical: Spacings.sm,
  );
  static const EdgeInsets chip = EdgeInsets.symmetric(
    horizontal: Spacings.md,
    vertical: Spacings.xs,
  );
  static const EdgeInsets input = EdgeInsets.symmetric(
    horizontal: Spacings.lg,
    vertical: Spacings.md,
  );
  static const EdgeInsets sectionHeader = EdgeInsets.fromLTRB(
    Spacings.lg,
    Spacings.xl,
    Spacings.lg,
    Spacings.sm,
  );
  static const EdgeInsets sheetHandle = EdgeInsets.symmetric(
    vertical: Spacings.sm,
  );
  static const EdgeInsets dialog = EdgeInsets.fromLTRB(
    Spacings.xl,
    Spacings.xl,
    Spacings.xl,
    Spacings.lg,
  );
  static const EdgeInsets iconButton = EdgeInsets.all(Spacings.sm);
  static const EdgeInsets segmented = EdgeInsets.all(Spacings.xxs);
  static const EdgeInsets mapTopBar = EdgeInsets.symmetric(
    horizontal: Spacings.md,
    vertical: Spacings.sm,
  );

  /// Every control and the sheet on the map keep 16 from the screen edge.
  static const EdgeInsets mapEdge = EdgeInsets.all(Spacings.lg);
  static const EdgeInsets badge = EdgeInsets.symmetric(
    horizontal: Spacings.xs,
    vertical: Spacings.xxxs,
  );
}
