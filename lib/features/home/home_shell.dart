import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../core/navigation/app_routes.dart';
import '../../data/models/app_user.dart';
import '../../domain/map/overlay_visibility.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_navigation.dart';
import '../../shared/widgets/auto_hide_overlay.dart';
import '../../shared/widgets/system_bars.dart';
import '../connections/connections_screen.dart';
import '../groups/groups_screen.dart';
import '../settings/settings_screen.dart';
import 'home_controller.dart';
import 'home_map_stage.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final Set<int> _mountedTabs = <int>{0};

  /// Some durante gestos no mapa; vale para as telas do mapa e para o menu.
  final OverlayVisibility _overlays = OverlayVisibility();

  /// Posição do item de notificações no menu (a 4ª); não é uma aba.
  static const int _notificationsNavIndex = 3;

  @override
  void dispose() {
    _overlays.dispose();
    super.dispose();
  }

  int _navIndexFor(HomeTab tab) => switch (tab) {
    HomeTab.home => 0,
    HomeTab.connections => 1,
    HomeTab.groups => 2,
    HomeTab.profile => 4,
  };

  void _onNavTap(HomeController home, int index) {
    switch (index) {
      case 0:
        home.selectTab(HomeTab.home);
      case 1:
        home.selectTab(HomeTab.connections);
      case 2:
        home.selectTab(HomeTab.groups);
      case _notificationsNavIndex:
        home.setHasUnreadNotifications(false);
        Navigator.of(context).pushNamed(AppRoutes.notifications);
      default:
        home.selectTab(HomeTab.profile);
    }
  }

  int _stackIndexFor(HomeTab tab) => switch (tab) {
    HomeTab.home => 0,
    HomeTab.connections => 1,
    HomeTab.groups => 2,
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
          context.services.groups,
        ]),
        builder: (BuildContext context, _) {
          final AppUser? user = context.services.groups.user;
          final int stackIndex = _stackIndexFor(home.tab);
          _mountedTabs.add(stackIndex);
          return PopScope(
            // Botão voltar: volta à Home ou limpa a seleção antes de fechar o app.
            canPop: home.tab == HomeTab.home && home.selectedMemberUid == null,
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
                  HomeMapStage(overlays: _overlays),
                  _mountedTabs.contains(1)
                      ? const ConnectionsScreen()
                      : const SizedBox.shrink(),
                  _mountedTabs.contains(2)
                      ? const GroupsScreen()
                      : const SizedBox.shrink(),
                  _mountedTabs.contains(3)
                      ? const SettingsScreen()
                      : const SizedBox.shrink(),
                ],
              ),
              bottomNavigationBar: AutoHideOverlay(
                visibility: _overlays,
                enabled: home.tab == HomeTab.home,
                child: AppNavigation(
                  currentIndex: _navIndexFor(home.tab),
                  onTap: (int i) => _onNavTap(home, i),
                  items: <AppNavigationItem>[
                    AppNavigationItem(
                      key: const ValueKey<String>('nav-home'),
                      icon: AppIcons.tabHome,
                      semanticLabel: l10n.tabHome,
                    ),
                    AppNavigationItem(
                      key: const ValueKey<String>('nav-connections'),
                      icon: AppIcons.tabConnections,
                      semanticLabel: l10n.tabConnections,
                    ),
                    AppNavigationItem(
                      key: const ValueKey<String>('nav-groups'),
                      icon: AppIcons.tabGroups,
                      semanticLabel: l10n.tabGroups,
                    ),
                    AppNavigationItem(
                      key: const ValueKey<String>('nav-notifications'),
                      icon: AppIcons.notifications,
                      semanticLabel: l10n.notificationsTitle,
                      showBadge: home.hasUnreadNotifications,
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
