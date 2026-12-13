import 'package:flutter/painting.dart';

import 'app_colors.dart';
import 'opacities.dart';

abstract final class Shadows {
  static final List<BoxShadow> floating = <BoxShadow>[
    BoxShadow(
      color: AppColors.shadow.withValues(alpha: Opacities.shadowMedium),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];
  static final List<BoxShadow> card = <BoxShadow>[
    BoxShadow(
      color: AppColors.shadow.withValues(alpha: Opacities.shadowLight),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];
  static final List<BoxShadow> sheet = <BoxShadow>[
    BoxShadow(
      color: AppColors.shadow.withValues(alpha: Opacities.shadowMedium),
      blurRadius: 20,
      offset: const Offset(0, -4),
    ),
  ];
  static final List<BoxShadow> marker = <BoxShadow>[
    BoxShadow(
      color: AppColors.shadow.withValues(alpha: Opacities.shadowStrong),
      blurRadius: 6,
      offset: const Offset(0, 2),
    ),
  ];
}
