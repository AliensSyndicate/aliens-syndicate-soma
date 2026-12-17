import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../core/navigation/app_routes.dart';
import '../../data/models/app_settings.dart';
import '../../data/models/app_user.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_dialog.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/option_selector.dart';
import '../../shared/widgets/section_header.dart';
import '../groups/group_controller.dart';

String unitLabel(AppLocalizations l10n, DistanceUnit u) => switch (u) {
  DistanceUnit.automatic => l10n.unitsAutomatic,
  DistanceUnit.imperial => l10n.unitsImperial,
  DistanceUnit.metric => l10n.unitsMetric,
};

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _pickUnits(BuildContext context) async {
    final AppLocalizations l10n = context.l10n;
    final DistanceUnit? unit = await showAppBottomSheet<DistanceUnit>(
      context,
      title: l10n.distanceUnits,
      builder: (BuildContext ctx) => OptionSelector<DistanceUnit>(
        options: DistanceUnit.values,
        selected: context.services.settings.value.distanceUnit,
        labelOf: (DistanceUnit u) => unitLabel(l10n, u),
        onChanged: (DistanceUnit u) => Navigator.of(ctx).pop(u),
      ),
    );
    if (unit != null && context.mounted) {
      await context.services.settings.update(
        (AppSettings s) => s.copyWith(distanceUnit: unit),
      );
    }
  }

  Future<void> _signOut(BuildContext context) async {
    final AppLocalizations l10n = context.l10n;
    final bool ok = await showConfirmDialog(
      context,
      title: l10n.signOutConfirmTitle,
      message: l10n.signOutConfirmBody,
      confirmLabel: l10n.signOut,
      cancelLabel: l10n.actionCancel,
    );
    if (!ok || !context.mounted) return;
    Navigator.of(context).popUntil((Route<dynamic> r) => r.isFirst);
    await context.services.session.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final GroupController groups = context.services.groups;
    return Scaffold(
      backgroundColor: BackgroundColors.grouped,
      appBar: AppTopBar(title: l10n.settings),
      body: ListenableBuilder(
        listenable: Listenable.merge(<Listenable>[
          groups,
          context.services.settings,
        ]),
        builder: (BuildContext context, _) {
          final AppUser? user = groups.user;
          return ListView(
            children: <Widget>[
              if (user != null)
                AppListTile(
                  leading: AppAvatar(
                    seed: user.uid,
                    initials: user.initials,
                    photoUrl: user.photoUrl,
                    size: Sizes.avatarLg,
                  ),
                  title: user.fullName,
                  subtitle: user.email,
                  showChevron: true,
                  onTap: () =>
                      Navigator.of(context).pushNamed(AppRoutes.account),
                ),
              SectionHeader(
                l10n.groupSettingsHeader(groups.activeGroup?.name ?? ''),
              ),
              AppListTile(
                leadingIcon: AppIcons.groupManagement,
                title: l10n.groupManagement,
                showChevron: true,
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.groupManagement),
              ),
              AppListTile(
                key: const ValueKey<String>('open-my-places'),
                leadingIcon: AppIcons.place,
                title: l10n.myPlaces,
                showChevron: true,
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.myPlaces),
              ),
              AppListTile(
                key: const ValueKey<String>('open-subscriptions'),
                leadingIcon: AppIcons.group,
                title: l10n.subscriptionsTitle,
                showChevron: true,
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.subscriptions),
              ),
              AppListTile(
                leadingIcon: AppIcons.notifications,
                title: l10n.smartNotifications,
                showChevron: true,
                onTap: () =>
                    Navigator.of(context)
                        .pushNamed(AppRoutes.smartNotifications),
              ),
              AppListTile(
                leadingIcon: AppIcons.locationSharing,
                title: l10n.locationSharing,
                showChevron: true,
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.locationSharing),
              ),
              SectionHeader(l10n.universalSettingsHeader),
              AppListTile(
                leadingIcon: AppIcons.account,
                title: l10n.account,
                showChevron: true,
                onTap: () => Navigator.of(context).pushNamed(AppRoutes.account),
              ),
              AppListTile(
                leadingIcon: AppIcons.route,
                title: l10n.distanceUnits,
                subtitle: unitLabel(
                  l10n,
                  context.services.settings.value.distanceUnit,
                ),
                showChevron: true,
                onTap: () => _pickUnits(context),
              ),
              AppListTile(
                leadingIcon: AppIcons.privacy,
                title: l10n.privacySecurity,
                showChevron: true,
                onTap: () => Navigator.of(context).pushNamed(AppRoutes.privacy),
              ),
              AppListTile(
                leadingIcon: AppIcons.about,
                title: l10n.about,
                showChevron: true,
                onTap: () => Navigator.of(context).pushNamed(AppRoutes.about),
              ),
              AppListTile(
                key: const ValueKey<String>('sign-out'),
                leadingIcon: AppIcons.logout,
                leadingIconColor: TextColors.danger,
                title: l10n.signOut,
                titleColor: TextColors.danger,
                showDivider: false,
                onTap: () => _signOut(context),
              ),
              const SizedBox(height: Spacings.xxl),
            ],
          );
        },
      ),
    );
  }
}
