import 'dart:ui';

import 'package:flutter/material.dart';

import '../foundation.dart';
import '../molecules/controls.dart';

class TabBarMenu extends StatelessWidget {
  final List<String> labels;
  final List<Glyph> icons;
  final int tab;
  final ValueChanged<int> onSelect;

  const TabBarMenu({
    super.key,
    required this.labels,
    required this.icons,
    required this.tab,
    required this.onSelect,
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
              labels.length * Dim.nav -
              Pad.menu.horizontal;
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
              height: Dim.nav + Pad.menu.vertical,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: ClipRRect(
                      key: const ValueKey('menuCapsule'),
                      borderRadius: Corners.pill,
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                        child: ColoredBox(
                          color: context.surface.withValues(alpha: 0.6),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            padding: Pad.menu,
                            child: SizedBox(
                              width:
                                  labels.length * Dim.nav +
                                  (labels.length - 1) * spacing,
                              height: Dim.nav,
                              child: Stack(
                                children: [
                                  AnimatedPositioned(
                                    duration: Motion.slide,
                                    curve: Curves.easeOutCubic,
                                    left: tab * (Dim.nav + spacing),
                                    width: Dim.nav,
                                    height: Dim.nav,
                                    child: const DecoratedBox(
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: InkTone.blue,
                                      ),
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    spacing: spacing,
                                    children: [
                                      for (final (index, label)
                                          in labels.indexed)
                                        NavigationItem(
                                          glyph: icons[index],
                                          label: label,
                                          selected: index == tab,
                                          onTap: () => onSelect(index),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}
