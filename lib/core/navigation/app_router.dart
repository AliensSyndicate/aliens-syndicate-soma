import 'package:flutter/material.dart';

import '../../features/circles/create_circle_screen.dart';
import '../../features/circles/invite_code_screen.dart';
import '../../features/circles/join_circle_screen.dart';
import '../../features/history/member_history_screen.dart';
import '../../features/places/place_editor_screen.dart';
import '../../features/safety/emergency_contacts_screen.dart';
import '../../features/safety/sos_screen.dart';
import '../../features/settings/account_screen.dart';
import '../../features/settings/circle_management_screen.dart';
import '../../features/settings/preference_screens.dart';
import '../../features/settings/settings_screen.dart';
import 'app_routes.dart';

/// Builds pushed screens from route names.
abstract final class AppRouter {
  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    final Object? args = settings.arguments;
    final Widget? page = switch (settings.name) {
      AppRoutes.settings => const SettingsScreen(),
      AppRoutes.account => const AccountScreen(),
      AppRoutes.circleManagement => const CircleManagementScreen(),
      AppRoutes.locationSharing => const LocationSharingScreen(),
      AppRoutes.smartNotifications => const SmartNotificationsScreen(),
      AppRoutes.driveDetection => const DriveDetectionScreen(),
      AppRoutes.privacy => const PrivacyScreen(),
      AppRoutes.about => const AboutScreen(),
      AppRoutes.createCircle => const CreateCircleScreen(),
      AppRoutes.joinCircle => const JoinCircleScreen(),
      AppRoutes.inviteCode => InviteCodeScreen(circleId: args is String ? args : null),
      AppRoutes.placeEditor => PlaceEditorScreen(placeId: args is PlaceEditorArgs ? args.placeId : null),
      AppRoutes.memberHistory when args is MemberHistoryArgs => MemberHistoryScreen(memberUid: args.memberUid),
      AppRoutes.emergencyContacts => const EmergencyContactsScreen(),
      AppRoutes.sos => const SosScreen(),
      _ => null,
    };
    if (page == null) return null;
    return MaterialPageRoute<dynamic>(
      settings: settings,
      fullscreenDialog: settings.name == AppRoutes.sos,
      builder: (_) => page,
    );
  }
}
