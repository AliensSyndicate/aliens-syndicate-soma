import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../data/models/circle.dart';
import '../../data/models/circle_member.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_dialog.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';
import '../circles/circle_controller.dart';

/// Takes people out of a group. Lists the other members; any member can
/// remove any other, no approval is needed. To leave oneself, use "Leave".
class RemoveMembersScreen extends StatefulWidget {
  /// [groupId] null means the group currently on the map.
  const RemoveMembersScreen({super.key, this.groupId});

  final String? groupId;

  @override
  State<RemoveMembersScreen> createState() => _RemoveMembersScreenState();
}

class _RemoveMembersScreenState extends State<RemoveMembersScreen> {
  String? _id;
  final Set<String> _busy = <String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _id ??= widget.groupId ?? context.services.circles.activeCircle?.id;
  }

  Future<void> _remove(Circle group, CircleMember member) async {
    final AppLocalizations l10n = context.l10n;
    final bool confirmed = await showConfirmDialog(
      context,
      title: l10n.groupRemoveTitle(member.firstName),
      message: l10n.groupRemoveBody,
      confirmLabel: l10n.groupRemoveAction,
      cancelLabel: l10n.actionCancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy.add(member.uid));
    try {
      await context.services.circles.removeMember(group.id, member.uid);
      if (mounted) {
        showAppSnack(context, l10n.groupMemberRemoved(member.firstName));
      }
    } on Object catch (e) {
      if (mounted) showAppSnack(context, l10n.errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy.remove(member.uid));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final CircleController circles = context.services.circles;
    return Scaffold(
      backgroundColor: BackgroundColors.grouped,
      appBar: AppTopBar(title: l10n.groupRemoveMember, divider: false),
      body: ListenableBuilder(
        listenable: circles,
        builder: (BuildContext context, _) {
          final Circle? group = _id == null ? null : circles.circleById(_id!);
          if (group == null) return const SizedBox.shrink();
          // Everyone but the signed-in person, who leaves with "Leave group".
          final List<CircleMember> others = circles
              .groupMembersOf(group.id)
              .where((CircleMember m) => m.uid != circles.uid)
              .toList();
          if (others.isEmpty) {
            return Center(
              child: EmptyState(
                icon: AppIcons.group,
                title: l10n.groupRemoveNoMembersTitle,
                message: l10n.groupRemoveNoMembersBody,
              ),
            );
          }
          return ListView(
            padding: EdgeInsets.only(
              top: Spacings.sm,
              bottom: MediaQuery.paddingOf(context).bottom + Spacings.xl,
            ),
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Spacings.lg,
                  vertical: Spacings.sm,
                ),
                child: Text(l10n.groupRemoveHint, style: TextStyles.caption),
              ),
              for (final CircleMember m in others)
                AppListTile(
                  key: ValueKey<String>('member-${m.uid}'),
                  leading: AppAvatar(
                    seed: m.uid,
                    initials: m.initials,
                    photoUrl: m.photoUrl,
                    size: Sizes.avatarSm,
                  ),
                  title: m.fullName,
                  showDivider: false,
                  trailing: AppButton(
                    key: ValueKey<String>('remove-${m.uid}'),
                    label: l10n.groupRemoveAction,
                    variant: AppButtonVariant.danger,
                    expand: false,
                    loading: _busy.contains(m.uid),
                    onPressed: () => _remove(group, m),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
