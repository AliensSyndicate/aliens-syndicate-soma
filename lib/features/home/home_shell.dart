import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../data/models/app_user.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_navigation.dart';
import '../../shared/widgets/system_bars.dart';
import '../connections/connections_screen.dart';
import '../groups/groups_screen.dart';
import '../settings/settings_screen.dart';
import 'home_controller.dart';
import 'home_feed_map_stage.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final Set<int> _mountedTabs = <int>{0};

  int _stackIndexFor(HomeTab tab) => switch (tab) {
    HomeTab.home || HomeTab.feed => 0,
    HomeTab.groups => 1,
    HomeTab.connections => 2,
    HomeTab.profile => 3,
  };

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final HomeController home = context.services.home;
    return SystemBars.transparent(
      child: ListenableBuilder(
        listenable: Listenable.merge(<Listenable>[
          home,
          context.services.circles,
        ]),
        builder: (BuildContext context, _) {
          final AppUser? user = context.services.circles.user;
          final int stackIndex = _stackIndexFor(home.tab);
          _mountedTabs.add(stackIndex);
          return PopScope(
            // Botão voltar: volta à Home ou limpa a seleção antes de fechar o app.
            canPop:
                home.tab == HomeTab.home && home.selectedMemberUid == null,
            onPopInvokedWithResult: (bool didPop, Object? result) {
              if (didPop) return;
              if (home.tab != HomeTab.home) {
                home.selectTab(HomeTab.home);
              } else {
                home.selectMember(null);
              }
            },
            child: Scaffold(
              backgroundColor: BackgroundColors.screen,
              extendBody: true,
              body: IndexedStack(
                index: stackIndex,
                children: <Widget>[
                  const HomeFeedMapStage(),
                  _mountedTabs.contains(1)
                      ? const GroupsScreen()
                      : const SizedBox.shrink(),
                  _mountedTabs.contains(2)
                      ? const ConnectionsScreen()
                      : const SizedBox.shrink(),
                  _mountedTabs.contains(3)
                      ? const SettingsScreen()
                      : const SizedBox.shrink(),
                ],
              ),
              bottomNavigationBar: AppNavigation(
                currentIndex: home.tab.index,
                onTap: (int i) => home.selectTab(HomeTab.values[i]),
                items: <AppNavigationItem>[
                  AppNavigationItem(
                    key: const ValueKey<String>('nav-home'),
                    icon: AppIcons.tabHome,
                    semanticLabel: l10n.tabHome,
                  ),
                  AppNavigationItem(
                    key: const ValueKey<String>('nav-feed'),
                    icon: AppIcons.tabFeed,
                    semanticLabel: l10n.tabFeed,
                  ),
                  AppNavigationItem(
                    key: const ValueKey<String>('nav-groups'),
                    icon: AppIcons.tabGroups,
                    semanticLabel: l10n.tabGroups,
                  ),
                  AppNavigationItem(
                    key: const ValueKey<String>('nav-connections'),
                    icon: AppIcons.tabConnections,
                    semanticLabel: l10n.tabConnections,
                  ),
                  AppNavigationItem(
                    key: const ValueKey<String>('nav-profile'),
                    semanticLabel: l10n.tabProfile,
                    builder: (bool selected) =>
                        _NavProfileAvatar(user: user, selected: selected),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _NavProfileAvatar extends StatelessWidget {
  const _NavProfileAvatar({required this.user, required this.selected});

  final AppUser? user;
  final bool selected;

  @override
  Widget build(BuildContext context) => AppAvatar(
    seed: user?.uid ?? '',
    initials: user?.initials ?? '?',
    photoUrl: user?.photoUrl,
    size: Sizes.avatarSm,
    ringColor: selected ? TextColors.onBrand : null,
    ringWidth: BorderWidths.regular,
  );
}
