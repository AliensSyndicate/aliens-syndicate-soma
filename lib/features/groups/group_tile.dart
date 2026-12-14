import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../data/models/circle.dart';
import '../../data/models/circle_member.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_icon.dart';

/// A group as a rounded square holding its members' pictures, with the name
/// and member count underneath. The last cell is a "+" that adds people.
class GroupTile extends StatelessWidget {
  const GroupTile({
    super.key,
    required this.group,
    required this.members,
    required this.onOpen,
    required this.onAddPeople,
  });

  final Circle group;

  /// Members to draw, the signed-in person first.
  final List<CircleMember> members;
  final VoidCallback onOpen;
  final VoidCallback onAddPeople;

  /// Pictures drawn before the "+" cell; the rest are only counted.
  static const int maxPictures = 8;

  static const double _gap = 6;
  static const double _inset = 14;

  /// Columns for [cells] items, so the grid stays compact: one big picture, a
  /// pair, a square, then three across.
  static int columnsFor(int cells) => cells <= 1 ? 1 : (cells <= 4 ? 2 : 3);

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final List<CircleMember> shown = members.take(maxPictures).toList();
    // The "+" is always the last cell; a group with nobody loaded yet shows
    // the group's own initials instead of an empty square.
    final int cells = shown.length + 1;
    final int columns = columnsFor(cells);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onOpen,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          AspectRatio(
            aspectRatio: 1,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: BackgroundColors.surfaceMuted,
                shape: RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.circular(Radii.xl + Radii.md),
                ),
              ),
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints box) {
                  final double inner = box.maxWidth - _inset * 2;
                  final double size = ((inner - (columns - 1) * _gap) / columns)
                      .clamp(0, Sizes.avatarXl);
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(_inset),
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        runAlignment: WrapAlignment.center,
                        spacing: _gap,
                        runSpacing: _gap,
                        children: <Widget>[
                          if (shown.isEmpty)
                            AppAvatar(
                              seed: group.id,
                              initials: group.initials,
                              photoUrl: group.photoUrl,
                              size: size,
                            ),
                          for (final CircleMember m in shown)
                            AppAvatar(
                              seed: m.uid,
                              initials: m.initials,
                              photoUrl: m.photoUrl,
                              size: size,
                            ),
                          _AddCell(
                            key: ValueKey<String>('group-add-${group.id}'),
                            size: size,
                            label: l10n.groupAddPeople,
                            onTap: onAddPeople,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: Spacings.sm),
          Text(
            group.name,
            style: TextStyles.bodyStrong,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Spacings.xxxs),
          Text(
            l10n.membersCount(group.memberIds.length),
            style: TextStyles.footnote,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _AddCell extends StatelessWidget {
  const _AddCell({
    super.key,
    required this.size,
    required this.label,
    required this.onTap,
  });

  final double size;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          color: BackgroundColors.disabled,
          shape: BoxShape.circle,
        ),
        child: Center(
          child: AppIcon(
            AppIcons.add,
            size: (size * 0.5).clamp(IconSizes.sm, IconSizes.xl),
            color: TextColors.tertiary,
          ),
        ),
      ),
    ),
  );
}
