import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../core/navigation/app_routes.dart';
import '../../data/models/circle.dart';
import '../../data/models/circle_member.dart';
import '../../shared/widgets/action_card.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_dialog.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/app_switch.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/section_header.dart';
import '../circles/circle_controller.dart';

/// Everything about one group: details, members, adding and removing members,
/// the person's own location sharing and leaving.
///
/// There is no administrator. Every member can edit the group, add members
/// (only their connections) and remove members, with no vote.
class GroupDetailScreen extends StatefulWidget {
  /// [groupId] null means the group currently on the map.
  const GroupDetailScreen({super.key, this.groupId});

  final String? groupId;

  @override
  State<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends State<GroupDetailScreen> {
  String? _id;
  bool _closing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_id != null) return;
    final CircleController circles = context.services.circles;
    final String? id = widget.groupId ?? circles.activeCircle?.id;
    _id = id;
  }

  Future<bool> _guard(Future<void> Function() action) async {
    try {
      await action();
      return true;
    } on Object catch (e) {
      if (mounted) showAppSnack(context, context.l10n.errorMessage(e));
      return false;
    }
  }

  Future<void> _leave(Circle group) async {
    final AppLocalizations l10n = context.l10n;
    final bool ok = await showConfirmDialog(
      context,
      title: l10n.leaveCircleTitle(group.name),
      message: group.memberIds.length <= 1
          ? l10n.groupLeaveLastBody
          : l10n.leaveCircleBody,
      confirmLabel: l10n.leaveCircle,
      cancelLabel: l10n.actionCancel,
      destructive: true,
    );
    if (!ok || !mounted) return;
    final NavigatorState nav = Navigator.of(context);
    _closing = true;
    final bool left = await _guard(
      () => context.services.circles.leaveGroup(group.id),
    );
    if (left) {
      nav.popUntil((Route<dynamic> r) => r.isFirst);
    } else {
      _closing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final CircleController circles = context.services.circles;
    return Scaffold(
      backgroundColor: BackgroundColors.screen,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: circles,
          builder: (BuildContext context, _) {
            final Circle? group = _id == null ? null : circles.circleById(_id!);
            if (group == null) {
              // Left the group, or was removed from it: nothing to manage here.
              if (!_closing) {
                _closing = true;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) Navigator.of(context).maybePop();
                });
              }
              return const SizedBox.shrink();
            }
            return _body(context, circles, group);
          },
        ),
      ),
    );
  }

  Widget _body(BuildContext context, CircleController circles, Circle group) {
    final AppLocalizations l10n = context.l10n;
    final List<CircleMember> members = circles.groupMembersOf(group.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _Header(
          title: group.name,
          onBack: () => Navigator.of(context).maybePop(),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: Spacings.lg),
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Spacings.lg,
                  Spacings.md,
                  Spacings.lg,
                  0,
                ),
                child: _InfoCard(group: group, onTap: () => _edit(group)),
              ),
              Padding(
                padding: const EdgeInsets.only(left: Spacings.lg),
                child: SectionHeader(l10n.membersHeader(members.length)),
              ),
              // Everyone, four per line; the page grows and scrolls.
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: Spacings.lg),
                crossAxisCount: 4,
                mainAxisSpacing: Spacings.md,
                crossAxisSpacing: 0,
                mainAxisExtent: _memberRowHeight,
                children: <Widget>[
                  if (!group.isFull)
                    _AddMemberCell(
                      onTap: () => _addPeople(group),
                      label: l10n.groupAddAction,
                      sublabel: l10n.groupAddPeopleSub,
                    ),
                  for (final CircleMember m in members)
                    _MemberCell(
                      key: ValueKey<String>('member-${m.uid}'),
                      member: m,
                      label: m.uid == circles.uid ? l10n.groupYou : m.firstName,
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(left: Spacings.lg),
                child: SectionHeader(l10n.settings),
              ),
              // Two cards per line; the page itself scrolls.
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: Spacings.lg),
                crossAxisCount: 2,
                mainAxisSpacing: Spacings.md,
                crossAxisSpacing: Spacings.md,
                mainAxisExtent: _settingCardHeight,
                children: <Widget>[
                  ActionCard(
                    key: const ValueKey<String>('group-add-people'),
                    icon: AppIcons.userAdd,
                    title: l10n.groupAddPeople,
                    onTap: () => _addPeople(group),
                  ),
                  ActionCard(
                    key: const ValueKey<String>('group-sharing'),
                    icon: AppIcons.mapLocation,
                    title: l10n.groupLocationHeader,
                    body: l10n.groupShareLocationShort,
                    trailing: AppSwitch(
                      value: circles.sharingIn(group.id),
                      onChanged: (bool v) => _guard(
                        () => circles.setLocationSharing(group.id, enabled: v),
                      ),
                    ),
                  ),
                  ActionCard(
                    key: const ValueKey<String>('group-edit'),
                    icon: AppIcons.edit,
                    title: l10n.groupEditTitle,
                    onTap: () => _edit(group),
                  ),
                  ActionCard(
                    key: const ValueKey<String>('group-remove-members'),
                    icon: AppIcons.userRemove,
                    title: l10n.groupRemoveMember,
                    onTap: () => _removePeople(group),
                  ),
                  ActionCard(
                    key: const ValueKey<String>('group-leave'),
                    icon: AppIcons.logout,
                    title: l10n.leaveCircle,
                    danger: true,
                    onTap: () => _leave(group),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  static const double _memberRowHeight = 112;
  static const double _settingCardHeight = 172;

  void _edit(Circle group) =>
      Navigator.of(context).pushNamed(AppRoutes.groupEdit, arguments: group.id);

  void _removePeople(Circle group) =>
      Navigator.of(context)
          .pushNamed(AppRoutes.groupRemoveMembers, arguments: group.id);

  void _addPeople(Circle group) {
    if (group.isFull) {
      showAppSnack(context, context.l10n.errorGroupFull(Circle.maxMembers));
      return;
    }
    Navigator.of(context)
        .pushNamed(AppRoutes.groupAddMembers, arguments: group.id);
  }
}

/// Round button of the header.
class _RoundButton extends StatelessWidget {
  const _RoundButton({super.key, required this.icon, required this.onTap});

  final AppIconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Container(
      width: 48,
      height: 48,
      decoration: const BoxDecoration(
        color: BackgroundColors.surfaceMuted,
        shape: BoxShape.circle,
      ),
      child: Center(child: AppIcon(icon)),
    ),
  );
}

/// Back button and the group name with a caption.
class _Header extends StatelessWidget {
  const _Header({required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      Spacings.lg,
      Spacings.sm,
      Spacings.lg,
      Spacings.sm,
    ),
    child: Row(
      children: <Widget>[
        _RoundButton(
          key: const ValueKey<String>('group-back'),
          icon: AppIcons.back,
          onTap: onBack,
        ),
        Expanded(
          child: Text(
            title,
            style: TextStyles.subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ),
        // Same width as the back button, so the title stays centred.
        const SizedBox(width: 48),
      ],
    ),
  );
}

/// Name and description in one rounded card; tapping it edits the group.
class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.group, required this.onTap});

  static const double _picture = Sizes.avatarLg - 8;

  final Circle group;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final bool hasDescription = group.description.isNotEmpty;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: BackgroundColors.surfaceMuted,
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(Radii.xl + Radii.sm),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(Spacings.md),
          child: Column(
            children: <Widget>[
              Row(
                children: <Widget>[
                  AppAvatar(
                    seed: group.id,
                    initials: group.initials,
                    photoUrl: group.photoUrl,
                    size: _picture,
                  ),
                  const SizedBox(width: Spacings.md),
                  Expanded(
                    child: Text(
                      group.name,
                      style: TextStyles.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Spacings.md),
              // The icon sits in a box as wide as the picture above, centred on
              // the text, so the text lines up with the name.
              Row(
                children: <Widget>[
                  const SizedBox(
                    width: _picture,
                    child: Center(
                      child: AppIcon(
                        AppIcons.description,
                        color: TextColors.tertiary,
                      ),
                    ),
                  ),
                  const SizedBox(width: Spacings.md),
                  Expanded(
                    child: Text(
                      hasDescription
                          ? group.description
                          : l10n.groupAddDescription,
                      style: hasDescription
                          ? TextStyles.bodySecondary
                          : TextStyles.bodySecondary.copyWith(
                              color: TextColors.tertiary,
                            ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Spacings.xs),
            ],
          ),
        ),
      ),
    );
  }
}

/// A person in the horizontal row: picture, first name and role.
class _MemberCell extends StatelessWidget {
  const _MemberCell({super.key, required this.member, required this.label});

  final CircleMember member;
  final String label;

  @override
  Widget build(BuildContext context) => _RowCell(
    label: label,
    child: AppAvatar(
      seed: member.uid,
      initials: member.initials,
      photoUrl: member.photoUrl,
      size: _RowCell.picture,
    ),
  );
}

/// First cell of the row: adds people.
class _AddMemberCell extends StatelessWidget {
  const _AddMemberCell({
    required this.onTap,
    required this.label,
    required this.sublabel,
  });

  final VoidCallback onTap;
  final String label;
  final String sublabel;

  @override
  Widget build(BuildContext context) => _RowCell(
    key: const ValueKey<String>('group-add-cell'),
    onTap: onTap,
    label: label,
    sublabel: sublabel,
    child: Container(
      width: _RowCell.picture,
      height: _RowCell.picture,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: BorderColors.strong),
      ),
      child: const Center(
        child: AppIcon(
          AppIcons.add,
          size: IconSizes.lg,
          color: TextColors.brand,
        ),
      ),
    ),
  );
}

class _RowCell extends StatelessWidget {
  const _RowCell({
    super.key,
    required this.child,
    required this.label,
    this.sublabel,
    this.onTap,
  });

  static const double picture = Sizes.avatarLg;

  final Widget child;
  final String label;
  final String? sublabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: Spacings.xxxs),
      child: SizedBox(
        child: Column(
          children: <Widget>[
            child,
            const SizedBox(height: Spacings.sm),
            Text(
              label,
              style: TextStyles.bodyStrong,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (sublabel != null)
              Text(
                sublabel!,
                style: TextStyles.caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
      ),
    ),
  );
}
