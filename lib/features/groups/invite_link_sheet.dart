import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../data/models/group.dart';
import '../../data/models/group_invite.dart';
import '../../domain/invites/invite_link.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/section_header.dart';

Future<void> showInviteLinkSheet(BuildContext context, Group group) =>
    showAppBottomSheet<void>(
      context,
      title: context.l10n.inviteByLink,
      builder: (_) => _InviteLinkSheet(group: group),
    );

class _InviteLinkSheet extends StatefulWidget {
  const _InviteLinkSheet({required this.group});

  final Group group;

  @override
  State<_InviteLinkSheet> createState() => _InviteLinkSheetState();
}

class _InviteLinkSheetState extends State<_InviteLinkSheet> {
  CreatedInvite? _created;
  bool _busy = false;
  Stream<List<GroupInvite>>? _invites;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _invites ??= context.services.groups.watchInvites(widget.group.id);
  }

  String get _url => InviteLink.build(_created!.token);

  Future<void> _create() async {
    final AppLocalizations l10n = context.l10n;
    setState(() => _busy = true);
    try {
      final CreatedInvite created = await context.services.groups.createInvite(
        widget.group.id,
      );
      if (mounted) setState(() => _created = created);
    } on Object catch (e) {
      if (mounted) showAppSnack(context, l10n.errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _url));
    if (mounted) showAppSnack(context, context.l10n.inviteLinkCopied);
  }

  Future<void> _share() => context.services.backends.actions.shareText(
    context.l10n.inviteShareText(_url),
  );

  Future<void> _revoke(GroupInvite invite) async {
    final AppLocalizations l10n = context.l10n;
    try {
      await context.services.groups.revokeInvite(widget.group.id, invite.id);
      if (!mounted) return;
      if (_created?.inviteId == invite.id) setState(() => _created = null);
      showAppSnack(context, l10n.inviteRevoked);
    } on Object catch (e) {
      if (mounted) showAppSnack(context, l10n.errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final MaterialLocalizations dates = MaterialLocalizations.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        Spacings.xl,
        Spacings.sm,
        Spacings.xl,
        Spacings.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(l10n.inviteByLinkBody, style: TextStyles.bodySecondary),
          const SizedBox(height: Spacings.lg),
          if (_created == null)
            AppButton(
              key: const ValueKey<String>('invite-create'),
              label: l10n.inviteCreateLink,
              loading: _busy,
              onPressed: _create,
            )
          else ...<Widget>[
            Center(
              child: Container(
                padding: const EdgeInsets.all(Spacings.md),
                color: Colors.white,
                child: QrImageView(
                  key: const ValueKey<String>('invite-qr'),
                  data: _url,
                  size: 200,
                  backgroundColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: Spacings.md),
            SelectableText(
              _url,
              key: const ValueKey<String>('invite-link'),
              style: TextStyles.footnote,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: Spacings.xs),
            Text(
              l10n.inviteLinkOnce,
              style: TextStyles.footnote,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: Spacings.md),
            Row(
              children: <Widget>[
                Expanded(
                  child: AppButton(
                    key: const ValueKey<String>('invite-copy'),
                    label: l10n.connectionsCopyCode,
                    icon: AppIcons.copy,
                    variant: AppButtonVariant.secondary,
                    onPressed: _copy,
                  ),
                ),
                const SizedBox(width: Spacings.sm),
                Expanded(
                  child: AppButton(
                    key: const ValueKey<String>('invite-share'),
                    label: l10n.connectionsShareCode,
                    icon: AppIcons.share,
                    onPressed: _share,
                  ),
                ),
              ],
            ),
          ],
          StreamBuilder<List<GroupInvite>>(
            stream: _invites,
            builder: (BuildContext context, AsyncSnapshot<List<GroupInvite>> s) {
              final DateTime now = DateTime.now();
              final List<GroupInvite> active = <GroupInvite>[
                for (final GroupInvite i in s.data ?? const <GroupInvite>[])
                  if (i.stateAt(now) == InviteState.active) i,
              ];
              if (active.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  SectionHeader(l10n.inviteActiveHeader),
                  for (final GroupInvite i in active)
                    AppListTile(
                      key: ValueKey<String>('invite-${i.id}'),
                      title: l10n.inviteExpiresAt(
                        dates.formatShortDate(i.expiresAt),
                      ),
                      showDivider: false,
                      trailing: AppButton(
                        key: ValueKey<String>('invite-revoke-${i.id}'),
                        label: l10n.inviteRevoke,
                        variant: AppButtonVariant.text,
                        expand: false,
                        small: true,
                        onPressed: () => _revoke(i),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
