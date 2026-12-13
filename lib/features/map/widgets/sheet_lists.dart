import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/design/tokens.dart';
import '../../../core/l10n/formatters.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../data/models/circle_member.dart';
import '../../../data/models/place.dart';
import '../../../shared/widgets/app_icon.dart';
import '../../../shared/widgets/app_list_tile.dart';
import '../../../shared/widgets/feedback_views.dart';
import '../../circles/circle_controller.dart';
import 'member_row.dart';

/// Round tinted icon used as the leading visual of "add" rows.
class AddRowIcon extends StatelessWidget {
  const AddRowIcon({super.key, required this.icon});

  final AppIconData icon;

  @override
  Widget build(BuildContext context) => Container(
        width: Sizes.avatarMd,
        height: Sizes.avatarMd,
        decoration: const BoxDecoration(color: BackgroundColors.brandSoft, shape: BoxShape.circle),
        child: Center(child: AppIcon(icon, size: IconSizes.md, color: AppColors.primaryInk)),
      );
}

/// People tab of the map sheet.
List<Widget> peopleRows(
  BuildContext context, {
  required CircleController circles,
  required Formatters fmt,
  required ValueChanged<CircleMember> onSelect,
}) {
  final AppLocalizations l10n = context.l10n;
  final DateTime now = DateTime.now();
  return <Widget>[
    for (final CircleMember m in circles.members)
      MemberRow(member: m, isMe: m.uid == circles.uid, fmt: fmt, now: now, onTap: () => onSelect(m)),
    AppListTile(
      key: const ValueKey<String>('add-member'),
      leading: const AddRowIcon(icon: AppIcons.userAdd),
      title: l10n.addMember,
      titleColor: TextColors.brand,
      showDivider: false,
      onTap: () => Navigator.of(context).pushNamed(AppRoutes.inviteCode),
    ),
  ];
}

/// Items tab: Bluetooth trackers are not supported in this version.
List<Widget> itemRows(BuildContext context) {
  final AppLocalizations l10n = context.l10n;
  return <Widget>[
    EmptyState(icon: AppIcons.items, title: l10n.itemsEmptyTitle, message: l10n.itemsEmptyBody),
  ];
}

/// Places tab of the map sheet.
List<Widget> placeRows(
  BuildContext context, {
  required CircleController circles,
  required ValueChanged<Place> onSelect,
}) {
  final AppLocalizations l10n = context.l10n;
  final Set<String> withAlerts = circles.placesWithAlerts;
  return <Widget>[
    for (final Place p in circles.places)
      AppListTile(
        key: ValueKey<String>('place-row-${p.id}'),
        leading: const AddRowIcon(icon: AppIcons.place),
        title: p.name,
        subtitle: p.address,
        trailing: withAlerts.contains(p.id)
            ? const AppIcon(AppIcons.notifications, size: IconSizes.sm, color: AppColors.primaryInk)
            : null,
        showChevron: true,
        onTap: () => onSelect(p),
      ),
    AppListTile(
      key: const ValueKey<String>('add-place'),
      leading: const AddRowIcon(icon: AppIcons.add),
      title: l10n.addPlace,
      titleColor: TextColors.brand,
      showDivider: false,
      onTap: () => Navigator.of(context).pushNamed(AppRoutes.placeEditor, arguments: const PlaceEditorArgs()),
    ),
    if (circles.places.isEmpty)
      Padding(
        padding: Paddings.listTile,
        child: Text(l10n.placesEmptyHint, style: TextStyles.footnote),
      ),
  ];
}

/// Shortcut used by rows that open a place.
void openPlace(BuildContext context, Place place) => Navigator.of(context)
    .pushNamed(AppRoutes.placeEditor, arguments: PlaceEditorArgs(placeId: place.id));

/// Exposes the services' circle controller to builder helpers.
CircleController circlesOf(BuildContext context) => context.services.circles;
