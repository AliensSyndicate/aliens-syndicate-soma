import 'package:flutter/material.dart';

import '../../shared/widgets/map_markers.dart';
import '../../shared/widgets/system_bars.dart';
import '../design/tokens.dart';
import '../../features/feed/feed_screen.dart';
import '../../features/groups/add_members_screen.dart';
import '../../features/groups/group_detail_screen.dart';
import '../../features/groups/group_create_screen.dart';
import '../../features/groups/group_edit_screen.dart';
import '../../features/groups/remove_members_screen.dart';
import '../../features/history/member_history_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/places/place_editor_screen.dart';
import '../../features/search/search_screen.dart';
import '../../features/settings/account_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/settings/preference_screens.dart';
import 'app_routes.dart';

/// Builds pushed screens from route names.
abstract final class AppRouter {
  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    final Object? args = settings.arguments;
    final Widget? page = switch (settings.name) {
      AppRoutes.settings => const SettingsScreen(),
      AppRoutes.notifications => const NotificationsScreen(),
      AppRoutes.search => const SearchScreen(),
      AppRoutes.feed => const FeedScreen(),
      AppRoutes.account => const AccountScreen(),
      // The settings row manages the group on the map.
      AppRoutes.circleManagement => const GroupDetailScreen(),
      AppRoutes.groupDetail => GroupDetailScreen(
        groupId: args is String ? args : null,
      ),
      AppRoutes.groupEdit when args is String => GroupEditScreen(groupId: args),
      // null means the group on the map (the map sheet's "add" row).
      AppRoutes.groupAddMembers => AddMembersScreen(
        groupId: args is String ? args : null,
      ),
      AppRoutes.groupRemoveMembers => RemoveMembersScreen(
        groupId: args is String ? args : null,
      ),
      AppRoutes.locationSharing => const LocationSharingScreen(),
      AppRoutes.smartNotifications => const SmartNotificationsScreen(),
      AppRoutes.privacy => const PrivacyScreen(),
      AppRoutes.about => const AboutScreen(),
      AppRoutes.createCircle => const GroupCreateScreen(),
      AppRoutes.placeEditor => PlaceEditorScreen(
        placeId: args is PlaceEditorArgs ? args.placeId : null,
      ),
      AppRoutes.memberHistory when args is MemberHistoryArgs =>
        MemberHistoryScreen(memberUid: args.memberUid),
      _ => null,
    };
    if (page == null) return null;
    final Widget wrapped = SystemBars(
      color: _systemBarColor(settings.name),
      child: page,
    );
    return PageRouteBuilder<dynamic>(
      settings: settings,
      transitionDuration: MotionDurations.pageTransition,
      reverseTransitionDuration: MotionDurations.sheetExit,
      pageBuilder: (_, _, _) => wrapped,
      transitionsBuilder:
          (
            BuildContext context,
            Animation<double> animation,
            Animation<double> secondaryAnimation,
            Widget child,
          ) {
            if (reduceMotion(context)) return child;
            final Animation<Offset> slide =
                Tween<Offset>(
                  begin: const Offset(0.08, 0),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(
                    parent: animation,
                    curve: MotionCurves.springSoft,
                    reverseCurve: MotionCurves.exit,
                  ),
                );
            final Animation<double> fade = CurvedAnimation(
              parent: animation,
              curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
              reverseCurve: MotionCurves.exit,
            );
            return FadeTransition(
              opacity: fade,
              child: SlideTransition(position: slide, child: child),
            );
          },
    );
  }

  /// Background of each pushed screen, so the status and navigation bars match it.
  static Color _systemBarColor(String? name) => switch (name) {
    AppRoutes.settings ||
    AppRoutes.circleManagement ||
    AppRoutes.locationSharing ||
    AppRoutes.smartNotifications ||
    AppRoutes.privacy ||
    AppRoutes.about => BackgroundColors.grouped,
    _ => BackgroundColors.screen,
  };
}
