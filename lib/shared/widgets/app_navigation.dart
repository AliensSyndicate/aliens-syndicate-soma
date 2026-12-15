import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'app_icon.dart';
import 'glass_surface.dart';
import 'spring_motion.dart';

/// One button inside [AppNavigation]: either a Hugeicons glyph or a custom
/// widget builder (used for the profile avatar). Labels are exposed only to
/// accessibility via [semanticLabel].
class AppNavigationItem {
  const AppNavigationItem({
    this.icon,
    this.builder,
    required this.semanticLabel,
    this.key,
  }) : assert(icon != null || builder != null, 'Provide an icon or a builder');

  final AppIconData? icon;

  /// Custom content given whether this item is selected. Takes precedence over
  /// [icon].
  final Widget Function(bool selected)? builder;
  final String semanticLabel;
  final Key? key;
}

/// Main floating bottom navigation bar: frosted glass squircle capsule holding
/// icon-only squircle buttons. Unselected buttons share the menu background;
/// the selected button gets a darker squircle fill.
class AppNavigation extends StatelessWidget {
  const AppNavigation({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  final List<AppNavigationItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final ShapeBorder outerShape = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(Radii.navBar),
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        Spacings.lg,
        0,
        Spacings.lg,
        Spacings.md + MediaQuery.paddingOf(context).bottom,
      ),
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: outerShape),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: Glass.blur, sigmaY: Glass.blur),
          child: DecoratedBox(
            decoration: ShapeDecoration(color: Glass.tint, shape: outerShape),
            child: DecoratedBox(
              decoration: ShapeDecoration(
                gradient: Glass.fill,
                shape: outerShape,
              ),
              child: GlassScope(
                child: Padding(
                  padding: const EdgeInsets.all(Spacings.xs),
                  child: Row(
                    children: <Widget>[
                      for (int i = 0; i < items.length; i++) ...<Widget>[
                        if (i > 0) const SizedBox(width: Spacings.xxs),
                        Expanded(
                          child: _NavButton(
                            item: items[i],
                            selected: i == currentIndex,
                            onTap: () => onTap(i),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final AppNavigationItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ShapeBorder buttonShape = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(Radii.navButton),
    );

    return Semantics(
      button: true,
      selected: selected,
      label: item.semanticLabel,
      excludeSemantics: true,
      child: SpringPress(
        pressedScale: 0.90,
        child: GestureDetector(
          key: item.key,
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: MotionDurations.normal,
            curve: MotionCurves.springSoft,
            height: Heights.navButton,
            decoration: ShapeDecoration(
              color: selected ? Glass.navSelected : Colors.transparent,
              shape: buttonShape,
            ),
            child: Center(
              child: AnimatedScale(
                scale: selected ? 1.06 : 1.0,
                duration: MotionDurations.spring,
                curve: MotionCurves.springSnappy,
                child: item.builder != null
                    ? item.builder!(selected)
                    : AppIcon(
                        item.icon!,
                        size: IconSizes.lg,
                        color: selected
                            ? TextColors.inverse
                            : TextColors.tertiary,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
