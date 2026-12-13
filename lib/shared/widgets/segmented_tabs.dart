import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'glass_surface.dart';

/// Glass pill segmented control (People / Items / Places, plan tiers, days).
/// The selected segment is a lighter pane of glass.
class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({super.key, required this.labels, required this.selected, required this.onChanged, this.keys});

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;
  final List<Key>? keys;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: Heights.segmented,
        child: GlassSurface(
          borderRadius: Radii.segmented,
          blur: false,
          child: Padding(
            padding: Paddings.segmented,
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
                          color: i == selected ? Glass.selected : Colors.transparent,
                          borderRadius: Radii.segmented,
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
          ),
        ),
      );
}
