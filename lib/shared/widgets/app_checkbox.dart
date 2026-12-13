import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'app_icon.dart';

/// Round check used in selection lists.
class AppCheckbox extends StatelessWidget {
  const AppCheckbox({super.key, required this.value, this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: AnimatedContainer(
          duration: MotionDurations.fast,
          width: Sizes.checkbox,
          height: Sizes.checkbox,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: value ? AppColors.primary : BackgroundColors.surface,
            border: Border.all(
              color: value ? AppColors.primaryInk : BorderColors.strong,
              width: BorderWidths.regular,
            ),
          ),
          child: value
              ? const Center(child: AppIcon(AppIcons.check, size: IconSizes.xs, color: AppColors.onPrimary))
              : null,
        ),
      );
}
