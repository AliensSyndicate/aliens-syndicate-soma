import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'app_icon.dart';
import 'glass_surface.dart';
import 'spring_motion.dart';

/// Rótulos são expostos apenas para acessibilidade via [semanticLabel].
class AppNavigationItem {
  const AppNavigationItem({
    this.icon,
    this.builder,
    required this.semanticLabel,
    this.key,
    this.showBadge = false,
  }) : assert(icon != null || builder != null, 'Provide an icon or a builder');

  final AppIconData? icon;

  final Widget Function(bool selected)? builder;
  final String semanticLabel;
  final Key? key;

  /// Bolinha de aviso (ex.: notificações não lidas).
  final bool showBadge;
}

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
                child: Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    item.builder != null
                        ? item.builder!(selected)
                        : AppIcon(
                            item.icon!,
                            size: IconSizes.lg,
                            color: selected
                                ? TextColors.onBrand
                                : TextColors.secondary,
                          ),
                    if (item.showBadge)
                      Positioned(
                        top: -1,
                        right: -1,
                        child: IgnorePointer(
                          child: ElasticPopIn(
                            beginScale: 0.2,
                            duration: MotionDurations.spring,
                            child: Container(
                              key: const ValueKey<String>('nav-badge'),
                              width: Sizes.statusDot,
                              height: Sizes.statusDot,
                              decoration: const BoxDecoration(
                                color: AppColors.danger,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
