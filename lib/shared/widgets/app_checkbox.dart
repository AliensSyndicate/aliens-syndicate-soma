import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'app_icon.dart';
import 'spring_motion.dart';

class AppCheckbox extends StatelessWidget {
  const AppCheckbox({super.key, required this.value, this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => SpringPress(
        enabled: onChanged != null,
        pressedScale: 0.86,
        child: GestureDetector(
          onTap: onChanged == null ? null : () => onChanged!(!value),
          child: AnimatedScale(
            scale: value ? 1.0 : 0.94,
            duration: MotionDurations.spring,
            curve: MotionCurves.springSnappy,
            child: AnimatedContainer(
              duration: MotionDurations.fast,
              curve: MotionCurves.standard,
              width: Sizes.checkbox,
              height: Sizes.checkbox,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: value ? null : BackgroundColors.surface,
                gradient: value ? BackgroundColors.brandGradient : null,
                border: Border.all(
                  color: value ? AppColors.primary : BorderColors.strong,
                  width: BorderWidths.regular,
                ),
              ),
              child: Center(
                child: AnimatedScale(
                  scale: value ? 1.0 : 0.0,
                  duration: MotionDurations.spring,
                  curve: MotionCurves.spring,
                  child: const AppIcon(
                    AppIcons.check,
                    size: IconSizes.xs,
                    color: AppColors.onPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
