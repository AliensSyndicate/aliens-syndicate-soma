import 'package:flutter/material.dart';

import '../foundation.dart';
import 'navigation.dart';

/// Abas de texto em caixa alta, com a mesma largura e sem rolagem horizontal.
class FilterTabs extends StatelessWidget {
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  final bool underline;
  const FilterTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.underline = true,
  });

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(
        children: [
          for (final (i, label) in labels.indexed)
            Expanded(
              child: Semantics(
                selected: i == index,
                button: true,
                child: InkWell(
                  enableFeedback: false,
                  onTap: () => onChanged(i),
                  child: SizedBox(
                    height: Dim.tap,
                    child: Center(
                      child: Text(
                        label.toUpperCase(),
                        style: Type.small.copyWith(
                          fontWeight: Weight.bold,
                          color: i == index
                              ? InkTone.blue
                              : context.secondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      if (underline)
        LayoutBuilder(
          builder: (context, box) {
            final edge = navigationEdge(context);
            final width = box.maxWidth / labels.length;
            return SizedBox(
              height: edge.width,
              child: Stack(
                children: [
                  Positioned.fill(child: ColoredBox(color: edge.color)),
                  AnimatedPositioned(
                    duration: Motion.slide,
                    curve: Curves.easeOutCubic,
                    left: width * index,
                    top: 0,
                    bottom: 0,
                    width: width,
                    child: const ColoredBox(color: InkTone.blue),
                  ),
                ],
              ),
            );
          },
        ),
    ],
  );
}
