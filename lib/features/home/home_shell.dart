import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../shared/widgets/app_bottom_nav.dart';
import '../../shared/widgets/system_bars.dart';
import '../../data/models/app_user.dart';
import '../../shared/widgets/app_avatar.dart';
import '../connections/connections_tab.dart';
import '../feed/feed_tab.dart';
import '../map/location_tab.dart';
import '../search/search_tab.dart';
import '../settings/settings_screen.dart';
import 'home_controller.dart';

/// Signed-in home: five tabs kept alive in an indexed stack.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final HomeController home = context.services.home;
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        home,
        context.services.circles,
      ]),
      // Transparent status and navigation bars: the map is drawn behind them.
      builder: (BuildContext context, _) {
        final AppUser? user = context.services.circles.user;
        return SystemBars.transparent(
          child: Scaffold(
            backgroundColor: BackgroundColors.screen,
            // The body runs under the floating glass menu, so the content scrolls
            // visibly behind it instead of stopping above a black strip.
            extendBody: true,
            body: IndexedStack(
              index: home.tab.index,
              children: const <Widget>[
                LocationTab(),
                FeedTab(),
                SearchTab(),
                ConnectionsTab(),
                // Profile and settings.
                SettingsScreen(embedded: true),
              ],
            ),
            bottomNavigationBar: AppBottomNav(
              currentIndex: home.tab.index,
              onTap: (int i) => home.selectTab(HomeTab.values[i]),
              items: <AppBottomNavItem>[
                AppBottomNavItem(
                  icon: AppIcons.tabLocation,
                  semanticLabel: l10n.tabLocation,
                  key: const ValueKey<String>('tab-location'),
                ),
                AppBottomNavItem(
                  icon: AppIcons.tabFeed,
                  semanticLabel: l10n.tabFeed,
                  key: const ValueKey<String>('tab-feed'),
                ),
                AppBottomNavItem(
                  icon: AppIcons.tabSearch,
                  semanticLabel: l10n.tabSearch,
                  key: const ValueKey<String>('tab-search'),
                ),
                AppBottomNavItem(
                  icon: AppIcons.tabConnections,
                  semanticLabel: l10n.tabConnections,
                  key: const ValueKey<String>('tab-connections'),
                ),
                // The user's own picture; initials of first and last name when
                // there is no photo.
                AppBottomNavItem(
                  semanticLabel: l10n.tabProfile,
                  key: const ValueKey<String>('tab-profile'),
                  builder: (bool selected) =>
                      _ProfileAvatar(user: user, selected: selected),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The signed-in person's picture inside the round Profile button. Falls back
/// to the initials of the first and last name; ringed when selected.
class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.user, required this.selected});

  final AppUser? user;
  final bool selected;

  @override
  Widget build(BuildContext context) => AppAvatar(
    seed: user?.uid ?? '',
    initials: user?.initials ?? '?',
    photoUrl: user?.photoUrl,
    size: Sizes.navButton - Spacings.xs * 2,
    ringColor: selected ? AppColors.primary : null,
  );
}
