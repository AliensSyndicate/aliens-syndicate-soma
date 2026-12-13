import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'app_icon.dart';
import 'glass_surface.dart';

class AppBottomNavItem {
  const AppBottomNavItem({required this.icon, required this.label, this.key});

  final AppIconData icon;
  final String label;
  final Key? key;
}

/// Bottom tab bar of the home shell: a glass panel over the map.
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
    // menu sits above the Android navigation bar instead of under it.
    padding: EdgeInsets.fromLTRB(
      Spacings.lg,
      0,
      Spacings.lg,
      Spacings.lg + MediaQuery.paddingOf(context).bottom,
    ),
    child: GlassSurface(
      borderRadius: const BorderRadius.all(Radius.circular(Radii.xl)),
      child: SizedBox(
        height: Heights.bottomNav,
        child: Row(
          children: <Widget>[
            for (int i = 0; i < items.length; i++)
              Expanded(
                child: InkResponse(
                  key: items[i].key,
                  onTap: () => onTap(i),
                  child: Padding(
                    padding: Paddings.bottomNavItem,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        AppIcon(
                          items[i].icon,
                          size: IconSizes.md,
                          color: i == currentIndex
                              ? AppColors.primary
                              : TextColors.tertiary,
                        ),
                        const SizedBox(height: Spacings.xxs),
                        Text(
                          items[i].label,
                          style: TextStyles.caption.copyWith(
                            color: i == currentIndex
                                ? TextColors.brand
                                : TextColors.tertiary,
                            fontWeight: i == currentIndex
                                ? FontWeights.semibold
                                : FontWeights.medium,
                          ),
                        ),
                      ],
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
