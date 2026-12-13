import 'package:flutter/material.dart';

import 'app_checkbox.dart';
import 'app_list_tile.dart';

/// Single-choice list (roles, units, map style).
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
          for (final T option in options)
            AppListTile(
              title: labelOf(option),
              dense: true,
              onTap: () => onChanged(option),
              trailing: AppCheckbox(value: option == selected, onChanged: (_) => onChanged(option)),
            ),
        ],
      );
}
