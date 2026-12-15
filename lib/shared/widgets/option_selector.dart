import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'app_checkbox.dart';
import 'app_list_tile.dart';
import 'spring_motion.dart';

class OptionSelector<T> extends StatelessWidget {
  const OptionSelector({
    super.key,
    required this.options,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
  });

  final List<T> options;
  final T? selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (int i = 0; i < options.length; i++)
            ElasticPopIn(
              delay: Duration(milliseconds: (i * 28).clamp(0, 140)),
              duration: MotionDurations.normal,
              beginScale: 0.96,
              curve: MotionCurves.springSoft,
              slideOffset: const Offset(0, 8),
              child: SpringPress(
                pressedScale: 0.98,
                child: AppListTile(
                  title: labelOf(options[i]),
                  dense: true,
                  onTap: () => onChanged(options[i]),
                  trailing: AppCheckbox(
                    value: options[i] == selected,
                    onChanged: (_) => onChanged(options[i]),
                  ),
                ),
              ),
            ),
        ],
      );
}
