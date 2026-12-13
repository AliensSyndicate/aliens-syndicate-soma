import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'app_icon.dart';
import 'glass_surface.dart';

/// One round button of the bottom bar: a glyph, or any custom picture (the
/// profile avatar). There is no text; [semanticLabel] is read by screen readers.
class AppBottomNavItem {
  const AppBottomNavItem({
    this.icon,
    this.builder,
    required this.semanticLabel,
    this.key,
  }) : assert(icon != null || builder != null, 'Give an icon or a builder');

  final AppIconData? icon;

  /// Custom content, given whether the button is selected. Wins over [icon].
  final Widget Function(bool selected)? builder;
  final String semanticLabel;
  final Key? key;
}

/// Bottom bar of the home shell: separate round glass buttons floating over
/// the map, evenly spread, icons only.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  final List<AppBottomNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) => Padding(
    // 16px from the sides and the bottom edge, plus the system bar area so the
    // buttons sit above the Android navigation bar instead of under it.
    padding: EdgeInsets.fromLTRB(
      Spacings.lg,
      0,
      Spacings.lg,
      Spacings.lg + MediaQuery.paddingOf(context).bottom,
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        for (int i = 0; i < items.length; i++)
          _NavButton(
            item: items[i],
            selected: i == currentIndex,
            onTap: () => onTap(i),
          ),
      ],
    ),
  );
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.item, required this.selected, required this.onTap});

  final AppBottomNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: item.semanticLabel,
    excludeSemantics: true,
    child: GestureDetector(
      key: item.key,
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: Sizes.navButton,
        height: Sizes.navButton,
        child: GlassSurface(
          borderRadius: const BorderRadius.all(Radius.circular(Radii.pill)),
          color: selected ? Glass.selected : null,
          child: Center(
            child: item.builder != null
                ? item.builder!(selected)
                : AppIcon(
                    item.icon!,
                    size: IconSizes.lg,
                    color: selected ? AppColors.primary : TextColors.tertiary,
                  ),
          ),
        ),
      ),
    ),
  );
}
