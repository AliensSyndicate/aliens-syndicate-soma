import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';

class AppSwitch extends StatelessWidget {
  const AppSwitch({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => Switch.adaptive(
        value: value,
        onChanged: onChanged,
        activeTrackColor: AppColors.primary,
        activeThumbColor: AppColors.primaryInk,
        inactiveTrackColor: BorderColors.subtle,
        inactiveThumbColor: BackgroundColors.surface,
        trackOutlineColor: const WidgetStatePropertyAll<Color>(BorderColors.subtle),
      );
}
