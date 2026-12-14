import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../core/navigation/app_routes.dart';
import '../../data/models/app_settings.dart';
import '../../data/models/circle.dart';
import '../../data/models/place.dart';
import '../../services/location/location_source.dart';
import '../../services/permissions/permission_service.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/app_switch.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/permission_sheet.dart';
import '../../shared/widgets/section_header.dart';
import '../circles/circle_controller.dart';
import 'settings_controller.dart';

/// Turn location sharing on or off for each circle.
class LocationSharingScreen extends StatelessWidget {
  const LocationSharingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final CircleController circles = context.services.circles;
    return Scaffold(
      backgroundColor: BackgroundColors.grouped,
      appBar: AppTopBar(title: l10n.locationSharing),
      body: ListenableBuilder(
        listenable: circles,
        builder: (BuildContext context, _) => ListView(
          children: <Widget>[
            Padding(padding: Paddings.screenAll, child: Text(l10n.locationSharingBody, style: TextStyles.bodySecondary)),
            for (final Circle c in circles.circles)
              AppListTile(
                key: ValueKey<String>('sharing-${c.id}'),
                title: c.name,
                subtitle: circles.sharingIn(c.id) ? l10n.sharingOn : l10n.sharingOff,
                trailing: AppSwitch(
                  value: circles.sharingIn(c.id),
                  onChanged: (bool v) async {
                    if (v) {
                      final bool granted = await ensureAppPermission(
                        context,
                        AppPermission.location,
                      );
                      if (!granted || !context.mounted) return;
                    }
                    try {
                      await circles.setLocationSharing(c.id, enabled: v);
                    } on Object catch (e) {
                      if (context.mounted) showAppSnack(context, l10n.errorMessage(e));
                    }
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Which circle notifications this person receives.
class SmartNotificationsScreen extends StatelessWidget {
  const SmartNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SettingsController settings = context.services.settings;
    final CircleController circles = context.services.circles;
    return Scaffold(
      backgroundColor: BackgroundColors.grouped,
      appBar: AppTopBar(title: l10n.smartNotifications),
      body: ListenableBuilder(
        listenable: Listenable.merge(<Listenable>[settings, circles]),
        builder: (BuildContext context, _) {
          final AppSettings s = settings.value;
          final Set<String> alerted = circles.placesWithAlerts;
          return ListView(
            children: <Widget>[
              SectionHeader(l10n.placeAlertsHeader),
              for (final Place p in circles.places)
                AppListTile(
                  leadingIcon: AppIcons.place,
                  title: p.name,
                  subtitle: alerted.contains(p.id) ? l10n.alertsOn : l10n.alertsOff,
                  showChevron: true,
                  onTap: () => Navigator.of(context)
                      .pushNamed(AppRoutes.placeEditor, arguments: PlaceEditorArgs(placeId: p.id)),
                ),
              if (circles.places.isEmpty)
                Padding(padding: Paddings.listTile, child: Text(l10n.placesEmptyHint, style: TextStyles.footnote)),
              SectionHeader(l10n.otherAlertsHeader),
              AppListTile(
                title: l10n.lowBatteryAlerts,
                subtitle: l10n.lowBatteryAlertsBody,
                trailing: AppSwitch(
                  value: s.lowBatteryAlertsEnabled,
                  onChanged: (bool v) async {
                    if (v) {
                      final bool granted = await ensureAppPermission(
                        context,
                        AppPermission.notifications,
                      );
                      if (!granted || !context.mounted) return;
                    }
                    await settings.update(
                      (AppSettings x) => x.copyWith(lowBatteryAlertsEnabled: v),
                    );
                  },
                ),
              ),
              AppListTile(
                title: l10n.checkInAlerts,
                subtitle: l10n.checkInAlertsBody,
                showDivider: false,
                trailing: AppSwitch(
                  value: s.checkInNotificationsEnabled,
                  onChanged: (bool v) async {
                    if (v) {
                      final bool granted = await ensureAppPermission(
                        context,
                        AppPermission.notifications,
                      );
                      if (!granted || !context.mounted) return;
                    }
                    await settings.update(
                      (AppSettings x) => x.copyWith(checkInNotificationsEnabled: v),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Permission status and data handling.
class PrivacyScreen extends StatefulWidget {
  const PrivacyScreen({super.key});

  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> {
  bool _refreshed = false;

  // Reads inherited widgets here, not in initState: AppScope is not yet
  // available to initState.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_refreshed) return;
    _refreshed = true;
    context.services.tracker.refreshAccess();
  }

  String _accessLabel(AppLocalizations l10n, LocationAccess a) => switch (a) {
        LocationAccess.always => l10n.permissionAlways,
        LocationAccess.whileInUse => l10n.permissionWhileInUse,
        LocationAccess.denied || LocationAccess.deniedForever => l10n.permissionDenied,
        LocationAccess.serviceDisabled => l10n.permissionServiceOff,
      };

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Scaffold(
      backgroundColor: BackgroundColors.grouped,
      appBar: AppTopBar(title: l10n.privacySecurity),
      body: ListenableBuilder(
        listenable: context.services.tracker,
        builder: (BuildContext context, _) => ListView(
          children: <Widget>[
            SectionHeader(l10n.permissionsHeader),
            AppListTile(
              leadingIcon: AppIcons.tabLocation,
              title: l10n.locationPermission,
              subtitle: _accessLabel(l10n, context.services.tracker.access),
              showChevron: true,
              onTap: () async {
                final AppPermissionStatus current =
                    await context.services.backends.permissions.check(
                      AppPermission.location,
                    );
                if (!context.mounted) return;
                if (current == AppPermissionStatus.granted) {
                  await context.services.tracker.openSettings();
                } else {
                  await ensureAppPermission(context, AppPermission.location);
                }
              },
            ),
            AppListTile(
              leadingIcon: AppIcons.notifications,
              title: l10n.notificationPermission,
              subtitle: l10n.notificationPermissionBody,
              showChevron: true,
              onTap: () async {
                final AppPermissionStatus current =
                    await context.services.backends.permissions.check(
                      AppPermission.notifications,
                    );
                if (!context.mounted) return;
                if (current == AppPermissionStatus.granted) {
                  await context.services.backends.permissions.openSettings();
                } else {
                  await ensureAppPermission(
                    context,
                    AppPermission.notifications,
                  );
                }
              },
            ),
            SectionHeader(l10n.dataHeader),
            Padding(padding: Paddings.screenAll, child: Text(l10n.privacyBody, style: TextStyles.bodySecondary)),
          ],
        ),
      ),
    );
  }
}

/// App name and version.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const String version = String.fromEnvironment('APP_VERSION', defaultValue: '1.0.0');

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Scaffold(
      backgroundColor: BackgroundColors.grouped,
      appBar: AppTopBar(title: l10n.about),
      body: ListView(
        children: <Widget>[
          AppListTile(title: l10n.appName, subtitle: l10n.versionLabel(version)),
          AppListTile(title: l10n.mapDataSource, subtitle: l10n.mapAttribution, showDivider: false),
        ],
      ),
    );
  }
}
