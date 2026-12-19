import 'package:flutter/material.dart';

import '../foundation.dart';
import '../molecules/controls.dart';

class TabBarMenu extends StatelessWidget {
  final List<String> labels;
  final List<Glyph> icons;
  final int tab;
  final ValueChanged<int> onSelect;
  final String createLabel;
  final VoidCallback onCreate;

  const TabBarMenu({
    super.key,
    required this.labels,
    required this.icons,
    required this.tab,
    required this.onSelect,
    required this.createLabel,
    required this.onCreate,
  }) : assert(labels.length == icons.length);

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final available =
              constraints.maxWidth -
              (labels.length + 1) * Dim.nav -
              Gap.l -
              Pad.compact.horizontal;
          final inset = (available / 2).clamp(0.0, Gap.l);
          final spacing = labels.length < 2
              ? 0.0
              : ((available - 2 * inset) / (labels.length - 1)).clamp(
                  0.0,
                  Gap.l,
                );
          return Padding(
            padding: Pad.navigation.copyWith(left: inset, right: inset),
            child: SizedBox(
              height: Dim.nav + Pad.compact.vertical,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: Gap.l,
                children: [
                  Flexible(
                    child: Material(
                      color: context.surface,
                      borderRadius: Corners.pill,
                      clipBehavior: Clip.antiAlias,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: Pad.compact,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: spacing,
                          children: [
                            for (final (index, label) in labels.indexed)
                              NavigationItem(
                                glyph: icons[index],
                                label: label,
                                selected: index == tab,
                                onTap: () => onSelect(index),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  CreateButton(label: createLabel, onTap: onCreate),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}
