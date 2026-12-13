import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';

/// Pill segmented control (People / Items / Places, plan tiers, days).
class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({super.key, required this.labels, required this.selected, required this.onChanged, this.keys});

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;
  final List<Key>? keys;

  @override
  Widget build(BuildContext context) => Container(
        height: Heights.segmented,
        padding: Paddings.segmented,
        decoration: const BoxDecoration(color: BackgroundColors.chip, borderRadius: Radii.segmented),
        child: Row(
          children: <Widget>[
            for (int i = 0; i < labels.length; i++)
              Expanded(
                child: GestureDetector(
                  key: keys?[i],
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(i),
                  child: AnimatedContainer(
                    duration: MotionDurations.fast,
                    curve: MotionCurves.standard,
                    decoration: BoxDecoration(
                      color: i == selected ? BackgroundColors.surface : BackgroundColors.chip,
                      borderRadius: Radii.segmented,
                      boxShadow: i == selected ? Shadows.card : null,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      labels[i],
                      style: TextStyles.footnote.copyWith(
                        color: i == selected ? TextColors.primary : TextColors.secondary,
                        fontWeight: i == selected ? FontWeights.semibold : FontWeights.medium,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
}
