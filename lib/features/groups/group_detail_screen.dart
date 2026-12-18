import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../core/navigation/app_routes.dart';
import '../../data/models/group.dart';
import '../../data/models/group_member.dart';
import '../../shared/widgets/action_card.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_dialog.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/app_switch.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/section_header.dart';
import '../groups/group_controller.dart';
import '../../domain/plus/group_subscription.dart';
import '../plus/plus_controller.dart';
import '../plus/plus_group_section.dart';
import '../plus/plus_upsell_sheet.dart';
import 'invite_link_sheet.dart';
import 'join_requests_section.dart';

class GroupDetailScreen extends StatefulWidget {
  /// Se [groupId] for nulo, usa o grupo ativo no mapa.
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
    final GroupController groups = context.services.groups;
    final String? id = widget.groupId ?? groups.activeGroup?.id;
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

  Future<void> _leave(Group group) async {
    final AppLocalizations l10n = context.l10n;
    // Titular de um grupo Plus ativo: sair encerra o grupo (sem transferência).
    final GroupSubscription? sub = context.services.groups.subscriptionOf(group.id);
    final bool payerLeaving =
        sub != null && sub.isPayer(context.services.groups.uid);
    final bool ok = await showConfirmDialog(
      context,
      title: l10n.leaveGroupTitle(group.name),
      message: payerLeaving
          ? l10n.leavePlusPayerBody
          : group.memberIds.length <= 1
          ? l10n.groupLeaveLastBody
          : l10n.leaveGroupBody,
      confirmLabel: l10n.leaveGroup,
      cancelLabel: l10n.actionCancel,
      destructive: true,
    );
    if (!ok || !mounted) return;
    final NavigatorState nav = Navigator.of(context);
    _closing = true;
    final bool left = await _guard(
      () => context.services.groups.leaveGroup(group.id),
    );
    if (left) {
      nav.popUntil((Route<dynamic> r) => r.isFirst);
    } else {
      _closing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final GroupController groups = context.services.groups;
    return Scaffold(
      backgroundColor: BackgroundColors.screen,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: groups,
          builder: (BuildContext context, _) {
            final Group? group = _id == null ? null : groups.groupById(_id!);
            if (group == null) {
              // Saiu ou foi removido do grupo: fecha a tela automaticamente.
              if (!_closing) {
                _closing = true;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) Navigator.of(context).maybePop();
                });
              }
              return const SizedBox.shrink();
            }
            return _body(context, groups, group);
          },
        ),
      ),
    );
  }

  Stream<GroupSubscription?>? _subscription;

  Widget _body(BuildContext context, GroupController groups, Group group) {
    _subscription ??= context.services.plus.watch(group.id);
    return StreamBuilder<GroupSubscription?>(
      stream: _subscription,
      builder: (BuildContext context, AsyncSnapshot<GroupSubscription?> snap) =>
          _content(context, groups, group, snap.data),
    );
  }

  Widget _content(
    BuildContext context,
    GroupController groups,
    Group group,
    GroupSubscription? sub,
  ) {
    final AppLocalizations l10n = context.l10n;
    final List<GroupMember> members = groups.groupMembersOf(group.id);
    // Grupo Plus: só o titular adiciona, remove e convida. Grupo comum: todos.
    final bool manage = PlusController.canManage(sub, groups.uid);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AppScreenHeader(
          title: group.name,
          backKey: const ValueKey<String>('group-back'),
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
              PlusGroupSection(group: group, sub: sub),
              if (manage) JoinRequestsSection(groupId: group.id),
              Padding(
                padding: const EdgeInsets.only(left: Spacings.lg),
                child: SectionHeader(l10n.membersHeader(members.length)),
              ),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: Spacings.lg),
                crossAxisCount: 4,
                mainAxisSpacing: Spacings.md,
                crossAxisSpacing: 0,
                mainAxisExtent: _memberRowHeight,
                children: <Widget>[
                  if (manage)
                    _AddMemberCell(
                      onTap: () => _addPeople(group, sub),
                      label: l10n.groupAddAction,
                      sublabel: l10n.groupAddPeopleSub,
                    ),
                  for (final GroupMember m in members)
                    _MemberCell(
                      key: ValueKey<String>('member-${m.uid}'),
                      member: m,
                      label: m.uid == groups.uid ? l10n.groupYou : m.firstName,
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(left: Spacings.lg),
                child: SectionHeader(l10n.settings),
              ),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: Spacings.lg),
                crossAxisCount: 2,
                mainAxisSpacing: Spacings.md,
                crossAxisSpacing: Spacings.md,
                mainAxisExtent: _settingCardHeight,
                children: <Widget>[
                  if (manage)
                    ActionCard(
                      key: const ValueKey<String>('group-add-people'),
                      icon: AppIcons.userAdd,
                      title: l10n.groupAddPeople,
                      onTap: () => _addPeople(group, sub),
                    ),
                  if (manage)
                    ActionCard(
                      key: const ValueKey<String>('group-invite-link'),
                      icon: AppIcons.share,
                      title: l10n.inviteByLink,
                      onTap: () => showInviteLinkSheet(context, group),
                    ),
                  ActionCard(
                    key: const ValueKey<String>('group-sharing'),
                    icon: AppIcons.mapLocation,
                    title: l10n.groupLocationHeader,
                    body: l10n.groupShareLocationShort,
                    trailing: AppSwitch(
                      value: groups.sharingIn(group.id),
                      onChanged: (bool v) => _guard(
                        () => groups.setLocationSharing(group.id, enabled: v),
                      ),
                    ),
                  ),
                  ActionCard(
                    key: const ValueKey<String>('group-edit'),
                    icon: AppIcons.edit,
                    title: l10n.groupEditTitle,
                    onTap: () => _edit(group),
                  ),
                  if (manage)
                    ActionCard(
                      key: const ValueKey<String>('group-remove-members'),
                      icon: AppIcons.userRemove,
                      title: l10n.groupRemoveMember,
                      onTap: () => _removePeople(group),
                    ),
                  ActionCard(
                    key: const ValueKey<String>('group-leave'),
                    icon: AppIcons.logout,
                    title: l10n.leaveGroup,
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

  void _edit(Group group) =>
      Navigator.of(context).pushNamed(AppRoutes.groupEdit, arguments: group.id);

  void _removePeople(Group group) =>
      Navigator.of(context)
          .pushNamed(AppRoutes.groupRemoveMembers, arguments: group.id);

  /// O botão fica sempre ativo; no limite, mostra o caminho para ampliar a
  /// capacidade em vez de convidar além dela.
  void _addPeople(Group group, GroupSubscription? sub) {
    if (group.memberIds.length >= PlusController.capacityOf(sub)) {
      if (context.services.plus.available) {
        showPlusSheet(context, group: group, subscription: sub);
      } else {
        showAppSnack(context, context.l10n.errorGroupFull(Group.maxMembers));
      }
      return;
    }
    Navigator.of(context)
        .pushNamed(AppRoutes.groupAddMembers, arguments: group.id);
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.group, required this.onTap});

  static const double _picture = Sizes.avatarLg - 8;

  final Group group;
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
              // Usa a mesma largura da foto acima para alinhar o texto da descrição ao nome.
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

class _MemberCell extends StatelessWidget {
  const _MemberCell({super.key, required this.member, required this.label});

  final GroupMember member;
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
