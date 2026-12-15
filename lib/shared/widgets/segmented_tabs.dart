import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'glass_surface.dart';
import 'map_markers.dart';
import 'spring_motion.dart';

class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
    this.keys,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;
  final List<Key>? keys;

  @override
  Widget build(BuildContext context) {
    final int count = labels.length;
    final double alignmentX = count <= 1
        ? 0.0
        : -1.0 + 2.0 * (selected.clamp(0, count - 1) / (count - 1));
    final bool reduced = reduceMotion(context);
    return SizedBox(
      height: Heights.segmented,
      child: GlassSurface(
        borderRadius: Radii.segmented,
        blur: false,
        child: Padding(
          padding: Paddings.segmented,
          child: Stack(
            children: <Widget>[
              if (count > 0)
                Positioned.fill(
                  child: AnimatedAlign(
                    alignment: Alignment(alignmentX, 0),
                    duration: reduced ? Duration.zero : MotionDurations.spring,
                    curve: MotionCurves.springSoft,
                    child: FractionallySizedBox(
                      widthFactor: 1 / count,
                      heightFactor: 1,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          color: Glass.selected,
                          borderRadius: Radii.segmented,
                        ),
                      ),
                    ),
                  ),
                ),
              Row(
                children: <Widget>[
                  for (int i = 0; i < count; i++)
                    Expanded(
                      child: SpringPress(
                        pressedScale: 0.95,
                        child: GestureDetector(
                          key: keys?[i],
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onChanged(i),
                          child: Center(
                            child: AnimatedDefaultTextStyle(
                              duration: MotionDurations.fast,
                              curve: MotionCurves.standard,
                              style: TextStyles.footnote.copyWith(
                                color: i == selected
                                    ? TextColors.primary
                                    : TextColors.secondary,
                                fontWeight: i == selected
                                    ? FontWeights.semibold
                                    : FontWeights.medium,
                              ),
                              child: Text(labels[i]),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
