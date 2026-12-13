import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../core/navigation/app_routes.dart';
import '../../data/models/circle.dart';
import '../../data/models/circle_member.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_dialog.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/section_header.dart';
import '../circles/circle_controller.dart';
import '../circles/role_labels.dart';

/// Circle name, members (admin status, removal), invite and leave.
class CircleManagementScreen extends StatelessWidget {
  const CircleManagementScreen({super.key});

  Future<void> _rename(BuildContext context, Circle circle) async {
    final AppLocalizations l10n = context.l10n;
    final TextEditingController name = TextEditingController(text: circle.name);
    final String? result = await showAppBottomSheet<String>(
      context,
      title: l10n.renameCircle,
      builder: (BuildContext ctx) => Padding(
        padding: Paddings.screenAll,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AppTextField(controller: name, autofocus: true, textCapitalization: TextCapitalization.words),
            const SizedBox(height: Spacings.lg),
            AppButton(
              label: l10n.actionSave,
              onPressed: () {
                if (name.text.trim().isNotEmpty) Navigator.of(ctx).pop(name.text.trim());
              },
            ),
          ],
        ),
      ),
    );
    name.dispose();
    if (result == null || !context.mounted) return;
    await _guard(context, () => context.services.circles.renameCircle(result));
  }

  Future<void> _memberActions(BuildContext context, CircleController circles, CircleMember m) async {
    final AppLocalizations l10n = context.l10n;
    final String? action = await showAppBottomSheet<String>(
      context,
      title: m.fullName,
      builder: (BuildContext ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          AppListTile(
            leadingIcon: AppIcons.admin,
            title: m.isAdmin ? l10n.removeAdmin : l10n.makeAdmin,
            onTap: () => Navigator.of(ctx).pop('admin'),
          ),
          AppListTile(
            leadingIcon: AppIcons.userRemove,
            leadingIconColor: TextColors.danger,
            title: l10n.removeFromCircle,
            titleColor: TextColors.danger,
            showDivider: false,
            onTap: () => Navigator.of(ctx).pop('remove'),
          ),
        ],
      ),
    );
    if (!context.mounted) return;
    if (action == 'admin') {
      await _guard(context, () => circles.setAdmin(m.uid, isAdmin: !m.isAdmin));
    } else if (action == 'remove') {
      final bool ok = await showConfirmDialog(
        context,
        title: l10n.removeMemberTitle(m.firstName),
        message: l10n.removeMemberBody,
        confirmLabel: l10n.actionRemove,
        cancelLabel: l10n.actionCancel,
        destructive: true,
      );
      if (ok && context.mounted) await _guard(context, () => circles.removeMember(m.uid));
    }
  }

  Future<void> _leave(BuildContext context, Circle circle) async {
    final AppLocalizations l10n = context.l10n;
    final bool ok = await showConfirmDialog(
      context,
      title: l10n.leaveCircleTitle(circle.name),
      message: l10n.leaveCircleBody,
      confirmLabel: l10n.leaveCircle,
      cancelLabel: l10n.actionCancel,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    final NavigatorState nav = Navigator.of(context);
    final bool left = await _guard(context, context.services.circles.leaveActiveCircle);
    if (left) nav.popUntil((Route<dynamic> r) => r.isFirst);
  }

  Future<bool> _guard(BuildContext context, Future<void> Function() action) async {
    try {
      await action();
      return true;
    } on Object catch (e) {
      if (context.mounted) showAppSnack(context, context.l10n.errorMessage(e));
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final CircleController circles = context.services.circles;
    return Scaffold(
      backgroundColor: BackgroundColors.grouped,
      appBar: AppTopBar(title: l10n.circleManagement),
      body: ListenableBuilder(
        listenable: circles,
        builder: (BuildContext context, _) {
          final Circle? circle = circles.activeCircle;
          if (circle == null) return const SizedBox.shrink();
          return ListView(
            children: <Widget>[
              SectionHeader(l10n.circleName),
              AppListTile(
                title: circle.name,
                showChevron: circles.isAdmin,
                onTap: circles.isAdmin ? () => _rename(context, circle) : null,
              ),
              SectionHeader(l10n.membersHeader(circles.members.length)),
              for (final CircleMember m in circles.members)
                AppListTile(
                  leading: AppAvatar(seed: m.uid, initials: m.initials, photoUrl: m.photoUrl, size: Sizes.avatarSm),
                  title: m.uid == circles.uid ? l10n.memberYou(m.firstName) : m.fullName,
                  subtitle: <String>[
                    roleLabel(l10n, m.role),
                    if (m.isAdmin) l10n.adminLabel,
                  ].join(' · '),
                  showChevron: circles.isAdmin && m.uid != circles.uid,
                  onTap: circles.isAdmin && m.uid != circles.uid ? () => _memberActions(context, circles, m) : null,
                ),
              AppListTile(
                leadingIcon: AppIcons.userAdd,
                leadingIconColor: TextColors.brand,
                title: l10n.addMember,
                titleColor: TextColors.brand,
                onTap: () => Navigator.of(context).pushNamed(AppRoutes.inviteCode),
              ),
              const SizedBox(height: Spacings.xl),
              AppListTile(
                leadingIcon: AppIcons.logout,
                leadingIconColor: TextColors.danger,
                title: l10n.leaveCircle,
                titleColor: TextColors.danger,
                showDivider: false,
                onTap: () => _leave(context, circle),
              ),
            ],
          );
        },
      ),
    );
  }
}
