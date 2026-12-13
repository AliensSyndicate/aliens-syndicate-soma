import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'app_icon.dart';

class AppBottomNavItem {
  const AppBottomNavItem({required this.icon, required this.label, this.key});

  final AppIconData icon;
  final String label;
  final Key? key;
}

/// Bottom tab bar of the home shell.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.items, required this.currentIndex, required this.onTap});

  final List<AppBottomNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          color: BackgroundColors.navigationBar,
          border: Border(top: BorderSide(color: BorderColors.divider, width: BorderWidths.thin)),
        ),
        child: SafeArea(
          top: false,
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
                              color: i == currentIndex ? AppColors.primary : TextColors.tertiary,
                            ),
                            const SizedBox(height: Spacings.xxs),
                            Text(
                              items[i].label,
                              style: TextStyles.caption.copyWith(
                                color: i == currentIndex ? TextColors.brand : TextColors.tertiary,
                                fontWeight: i == currentIndex ? FontWeights.semibold : FontWeights.medium,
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
