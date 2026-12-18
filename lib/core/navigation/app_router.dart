import 'package:flutter/material.dart';

import '../../shared/widgets/map_markers.dart';
import '../../shared/widgets/system_bars.dart';
import '../design/tokens.dart';
import '../../features/auth/email_auth_screen.dart';
import '../../features/auth/legal_document_screen.dart';
import '../../features/groups/add_members_screen.dart';
import '../../features/groups/group_detail_screen.dart';
import '../../features/groups/group_create_screen.dart';
import '../../features/places/my_places_screen.dart';
import '../../features/plus/subscriptions_screen.dart';
import '../../features/schedule/schedule_screen.dart';
import '../../features/trips/trip_screen.dart';
import '../../features/groups/join_with_invite_screen.dart';
import '../../features/groups/group_edit_screen.dart';
import '../../features/groups/remove_members_screen.dart';
import '../../features/history/member_history_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/places/place_editor_screen.dart';
import '../../features/search/search_screen.dart';
import '../../features/settings/account_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/settings/location_privacy_screen.dart';
import '../../features/settings/preference_screens.dart';
import 'app_routes.dart';

abstract final class AppRouter {
  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    final Object? args = settings.arguments;
    final Widget? page = switch (settings.name) {
      AppRoutes.settings => const SettingsScreen(),
      AppRoutes.notifications => const NotificationsScreen(),
      AppRoutes.search => const SearchScreen(),
      AppRoutes.account => const AccountScreen(),
      // A linha das configurações gerencia o grupo ativo no mapa.
      AppRoutes.groupManagement => const GroupDetailScreen(),
      AppRoutes.groupDetail => GroupDetailScreen(
        groupId: args is String ? args : null,
      ),
      AppRoutes.groupEdit when args is String => GroupEditScreen(groupId: args),
      // null representa o grupo ativo no mapa (linha de adicionar no painel do mapa).
      AppRoutes.groupAddMembers => AddMembersScreen(
        groupId: args is String ? args : null,
      ),
      AppRoutes.groupRemoveMembers => RemoveMembersScreen(
        groupId: args is String ? args : null,
      ),
      AppRoutes.locationSharing => const LocationSharingScreen(),
      AppRoutes.smartNotifications => const SmartNotificationsScreen(),
      AppRoutes.privacy => const PrivacyScreen(),
      AppRoutes.locationPrivacy => const LocationPrivacyScreen(),
      AppRoutes.myPlaces => const MyPlacesScreen(),
      AppRoutes.subscriptions => const SubscriptionsScreen(),
      AppRoutes.trip => const TripScreen(),
      AppRoutes.schedule when args is String => ScheduleScreen(groupId: args),
      AppRoutes.about => const AboutScreen(),
      AppRoutes.createGroup => const GroupCreateScreen(),
      AppRoutes.joinWithInvite => JoinWithInviteScreen(
        initialLink: args is String ? args : null,
      ),
      AppRoutes.placeEditor => PlaceEditorScreen(
        placeId: args is PlaceEditorArgs ? args.placeId : null,
        initialCenter: args is PlaceEditorArgs ? args.initialCenter : null,
        initialAddress: args is PlaceEditorArgs ? args.initialAddress : null,
        initialName: args is PlaceEditorArgs ? args.initialName : null,
      ),
      AppRoutes.memberHistory when args is MemberHistoryArgs =>
        MemberHistoryScreen(memberUid: args.memberUid),
      AppRoutes.emailAuth => const EmailAuthScreen(),
      AppRoutes.legalDocument when args is LegalDocumentArgs =>
        LegalDocumentScreen(title: args.title, url: args.url),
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

  static Color _systemBarColor(String? name) => switch (name) {
    AppRoutes.settings ||
    AppRoutes.groupManagement ||
    AppRoutes.locationSharing ||
    AppRoutes.smartNotifications ||
    AppRoutes.privacy ||
    AppRoutes.locationPrivacy ||
    AppRoutes.myPlaces ||
    AppRoutes.subscriptions ||
    AppRoutes.trip ||
    AppRoutes.schedule ||
    AppRoutes.about => BackgroundColors.grouped,
    _ => BackgroundColors.screen,
  };
}
