import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import '../../domain/presence/member_status.dart';
import 'app_icon.dart';

/// Battery glyph with the fill level and percentage.
class BatteryIndicator extends StatelessWidget {
  const BatteryIndicator({
    super.key,
    required this.level,
    this.charging = false,
    required this.label,
  });

  final int? level;
  final bool charging;

  /// Already formatted percentage (e.g. "80%").
  final String label;

  Color get _color {
    if (charging) return AppColors.success;
    if (MemberStatusRules.isLowBattery(level)) return AppColors.danger;
    if ((level ?? 100) <= 30) return AppColors.warning;
    return AppColors.success;
  }

  @override
  Widget build(BuildContext context) {
    if (level == null) return const SizedBox.shrink();
    final double fraction = (level!.clamp(0, 100)) / 100;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (charging) ...<Widget>[
          AppIcon(
            AppIcons.batteryCharging,
            size: Sizes.batteryBadgeHeight,
            color: _color,
          ),
          const SizedBox(width: Spacings.xxs),
        ],
        Container(
          width: Sizes.batteryBadgeWidth,
          height: Sizes.batteryBadgeHeight,
          padding: const EdgeInsets.all(BorderWidths.regular),
          decoration: BoxDecoration(
            borderRadius: Radii.battery,
            border: Border.all(
              color: BorderColors.strong,
              width: BorderWidths.thin,
            ),
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: fraction,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: _color,
                  borderRadius: Radii.badge,
                ),
              ),
            ),
          ),
        ),
        Container(
          width: Sizes.batteryTipWidth,
          height: Sizes.batteryTipHeight,
          color: BorderColors.strong,
        ),
        const SizedBox(width: Spacings.xxs),
        Text(
          label,
          style: TextStyles.caption.copyWith(color: TextColors.secondary),
        ),
      ],
    );
  }
}
