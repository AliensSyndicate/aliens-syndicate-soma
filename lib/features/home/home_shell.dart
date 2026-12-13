import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../shared/widgets/app_bottom_nav.dart';
import '../../shared/widgets/system_bars.dart';
import '../driving/driving_tab.dart';
import '../map/location_tab.dart';
import '../membership/membership_tab.dart';
import '../safety/safety_tab.dart';
import 'home_controller.dart';

/// Signed-in home: four tabs kept alive in an indexed stack.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final HomeController home = context.services.home;
    return ListenableBuilder(
      listenable: home,
      // Transparent status and navigation bars: the map is drawn behind them.
      builder: (BuildContext context, _) => SystemBars.transparent(
        child: Scaffold(
          backgroundColor: BackgroundColors.screen,
          // The body runs under the floating glass menu, so the content scrolls
          // visibly behind it instead of stopping above a black strip.
          extendBody: true,
          body: IndexedStack(
            index: home.tab.index,
            children: const <Widget>[
              LocationTab(),
              DrivingTab(),
              SafetyTab(),
              MembershipTab(),
            ],
          ),
          bottomNavigationBar: AppBottomNav(
            currentIndex: home.tab.index,
            onTap: (int i) => home.selectTab(HomeTab.values[i]),
            items: <AppBottomNavItem>[
              AppBottomNavItem(
                icon: AppIcons.tabLocation,
                label: l10n.tabLocation,
                key: const ValueKey<String>('tab-location'),
              ),
              AppBottomNavItem(
                icon: AppIcons.tabDriving,
                label: l10n.tabDriving,
                key: const ValueKey<String>('tab-driving'),
              ),
              AppBottomNavItem(
                icon: AppIcons.tabSafety,
                label: l10n.tabSafety,
                key: const ValueKey<String>('tab-safety'),
              ),
              AppBottomNavItem(
                icon: AppIcons.tabMembership,
                label: l10n.tabMembership,
                key: const ValueKey<String>('tab-membership'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
