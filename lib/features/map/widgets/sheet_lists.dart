import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/design/tokens.dart';
import '../../../core/l10n/formatters.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../data/models/circle_member.dart';
import '../../../data/models/place.dart';
import '../../../shared/widgets/app_avatar.dart';
import '../../../shared/widgets/app_icon.dart';
import '../../../shared/widgets/app_list_tile.dart';
import '../../circles/circle_controller.dart';
import 'member_row.dart';

class AddRowIcon extends StatelessWidget {
  const AddRowIcon({super.key, required this.icon});

  final AppIconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: Sizes.avatarMd,
    height: Sizes.avatarMd,
    decoration: const BoxDecoration(
      color: BackgroundColors.brandSoft,
      shape: BoxShape.circle,
    ),
    child: Center(
      child: AppIcon(icon, size: IconSizes.md, color: AppColors.primary),
    ),
  );
}

List<Widget> peopleRows(
  BuildContext context, {
  required CircleController circles,
  required Formatters fmt,
  required ValueChanged<CircleMember> onSelect,
}) {
  final DateTime now = DateTime.now();
  return <Widget>[
    // Quem pausou fica oculto para outros, mas continua vendo a própria linha marcada como pausada.
    for (final CircleMember m in circles.members)
      if (m.uid == circles.uid || m.sharingLocation)
        MemberRow(
          member: m,
          isMe: m.uid == circles.uid,
          fmt: fmt,
          now: now,
          onTap: () => onSelect(m),
        ),
  ];
}

class ClosedMembersStrip extends StatelessWidget {
  const ClosedMembersStrip({
    super.key,
    required this.circles,
    required this.onSelect,
  });

  final CircleController circles;
  final ValueChanged<CircleMember> onSelect;

  static const double _slotWidth = 56;
  static const double height =
      Sizes.avatarMd + Spacings.xs + 18 + Spacings.md;

  @override
  Widget build(BuildContext context) {
    final List<CircleMember> visible = circles.members
        .where((CircleMember m) => m.uid == circles.uid || m.sharingLocation)
        .toList();
    if (visible.isEmpty) return const SizedBox(height: Spacings.md);
    return SizedBox(
      key: const ValueKey<String>('closed-members-strip'),
      height: height,
      child: ListView.separated(
        key: const ValueKey<String>('closed-members-list'),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(
          Spacings.lg,
          0,
          Spacings.lg,
          Spacings.md,
        ),
        itemCount: visible.length,
        separatorBuilder: (_, _) => const SizedBox(width: Spacings.sm),
        itemBuilder: (BuildContext context, int index) {
          final CircleMember m = visible[index];
          return SizedBox(
            width: _slotWidth,
            child: GestureDetector(
              key: ValueKey<String>('closed-member-${m.uid}'),
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelect(m),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  AppAvatar(
                    seed: m.uid,
                    initials: m.initials,
                    photoUrl: m.photoUrl,
                    size: Sizes.avatarMd,
                  ),
                  const SizedBox(height: Spacings.xs),
                  Text(
                    m.firstName,
                    style: TextStyles.caption.copyWith(
                      color: TextColors.primary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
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

AppIconData _iconForPlaceCategory(PlaceCategory category) => switch (category) {
  PlaceCategory.home => AppIcons.placeHome,
  PlaceCategory.school => AppIcons.placeSchool,
  PlaceCategory.work => AppIcons.placeWork,
  PlaceCategory.gym => AppIcons.speed,
  PlaceCategory.college => AppIcons.placeSchool,
  PlaceCategory.other => AppIcons.place,
};

Widget _placeTile(
  Place p, {
  required bool hasAlerts,
  required ValueChanged<Place> onSelect,
}) => AppListTile(
  key: ValueKey<String>('place-row-${p.id}'),
  leading: AddRowIcon(icon: _iconForPlaceCategory(p.category)),
  title: p.name,
  subtitle: p.address,
  trailing: hasAlerts
      ? const AppIcon(
          AppIcons.notifications,
          size: IconSizes.sm,
          color: AppColors.primary,
        )
      : null,
  showChevron: true,
  onTap: () => onSelect(p),
);

List<Widget> placeRows(
  BuildContext context, {
  required CircleController circles,
  required ValueChanged<Place> onSelect,
}) {
  final AppLocalizations l10n = context.l10n;
  final Set<String> withAlerts = circles.placesWithAlerts;
  return <Widget>[
    for (final Place p in circles.places)
      _placeTile(
        p,
        hasAlerts: withAlerts.contains(p.id),
        onSelect: onSelect,
      ),
    if (circles.places.isEmpty)
      Padding(
        padding: Paddings.listTile,
        child: Text(l10n.placesEmptyHint, style: TextStyles.footnote),
      ),
  ];
}

void openPlace(BuildContext context, Place place) => Navigator.of(context)
    .pushNamed(
      AppRoutes.placeEditor,
      arguments: PlaceEditorArgs(placeId: place.id),
    );

CircleController circlesOf(BuildContext context) => context.services.circles;
