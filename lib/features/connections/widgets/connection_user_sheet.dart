import 'package:flutter/material.dart';

import '../../../core/design/tokens.dart';
import '../../../core/l10n/l10n.dart';
import '../../../data/models/connection_user.dart';
import '../../../domain/connections/user_code.dart';
import '../../../shared/widgets/app_avatar.dart';
import '../../../shared/widgets/app_bottom_sheet.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/feedback_views.dart';
import '../connections_controller.dart';
import 'connection_list_item.dart';

/// Shows a summary sheet for [user] with their avatar, name, code, current
/// relationship status, and all actions available to the signed-in person.
Future<void> showConnectionUserSheet(
  BuildContext context, {
  required ConnectionUser user,
  required ConnectionsController controller,
}) => showAppBottomSheet<void>(
  context,
  builder: (_) => _ConnectionUserSheet(
    initialUser: user,
    controller: controller,
  ),
);

class _ConnectionUserSheet extends StatefulWidget {
  const _ConnectionUserSheet({
    required this.initialUser,
    required this.controller,
  });

  final ConnectionUser initialUser;
  final ConnectionsController controller;

  @override
  State<_ConnectionUserSheet> createState() => _ConnectionUserSheetState();
}

class _ConnectionUserSheetState extends State<_ConnectionUserSheet> {
  late ConnectionUser _user;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _user = widget.initialUser;
  }

  Future<void> _perform(ConnectionAction action) async {
    if (_busy) return;
    setState(() => _busy = true);
    final bool ok = await widget.controller.update(_user, action);
    if (!mounted) return;
    final AppLocalizations l10n = context.l10n;
    if (!ok) {
      setState(() => _busy = false);
      showAppSnack(context, l10n.connectionsActionError);
      return;
    }
    if (action == ConnectionAction.reject) {
      showAppSnack(context, l10n.connectionsRejected);
    }
    // Refresh the user's state from the controller list or by code lookup so
    // the sheet stays accurate if the person keeps it open.
    ConnectionUser? refreshed = _findInController(_user.id);
    if (refreshed == null && _user.userCode != null) {
      try {
        refreshed = await widget.controller.lookupCode(_user.userCode!);
      } on Object catch (_) {}
    }
    if (!mounted) return;
    if (refreshed != null) {
      setState(() {
        _user = refreshed!;
        _busy = false;
      });
    } else {
      Navigator.of(context).pop();
    }
  }

  ConnectionUser? _findInController(String id) {
    for (final ConnectionUser item in widget.controller.users) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final String displayName = _user.fullName.isEmpty
        ? l10n.connectionsUserFallbackName
        : _user.fullName;
    final String? code = UserCode.normalize(_user.userCode);
    final ConnectionAction primaryAction = connectionPrimaryAction(_user);
    final bool primaryHighlighted = !_user.following && !_user.pending;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        Spacings.xl,
        Spacings.sm,
        Spacings.xl,
        Spacings.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          AppAvatar(
            seed: _user.id,
            initials: _user.initials,
            photoUrl: _user.photoUrl,
            size: Sizes.avatarLg,
          ),
          const SizedBox(height: Spacings.md),
          Text(
            displayName,
            style: TextStyles.title,
            textAlign: TextAlign.center,
          ),
          if (code != null) ...<Widget>[
            const SizedBox(height: Spacings.xs),
            Text(
              UserCode.format(code),
              style: TextStyles.footnote.copyWith(
                fontWeight: FontWeights.semibold,
                color: TextColors.secondary,
              ),
            ),
          ],
          const SizedBox(height: Spacings.xs),
          Text(
            connectionRelationshipLabel(l10n, _user.relationship),
            style: TextStyles.footnote,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Spacings.xl),
          if (_user.incomingRequest) ...<Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: AppButton(
                    key: const ValueKey<String>('sheet-accept'),
                    label: l10n.connectionsAccept,
                    variant: AppButtonVariant.primary,
                    loading: _busy,
                    onPressed: _busy
                        ? null
                        : () => _perform(ConnectionAction.accept),
                  ),
                ),
                const SizedBox(width: Spacings.sm),
                Expanded(
                  child: AppButton(
                    key: const ValueKey<String>('sheet-reject'),
                    label: l10n.connectionsReject,
                    variant: AppButtonVariant.secondary,
                    onPressed: _busy
                        ? null
                        : () => _perform(ConnectionAction.reject),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Spacings.sm),
          ],
          AppButton(
            key: const ValueKey<String>('sheet-primary-action'),
            label: connectionPrimaryActionLabel(l10n, _user),
            variant: primaryHighlighted
                ? AppButtonVariant.primary
                : AppButtonVariant.secondary,
            loading: _busy && !_user.incomingRequest,
            onPressed: _busy ? null : () => _perform(primaryAction),
          ),
          if (_user.follower) ...<Widget>[
            const SizedBox(height: Spacings.sm),
            AppButton(
              key: const ValueKey<String>('sheet-remove-follower'),
              label: l10n.connectionsRemoveFollower,
              variant: AppButtonVariant.danger,
              onPressed: _busy
                  ? null
                  : () => _perform(ConnectionAction.removeFollower),
            ),
          ],
        ],
      ),
    );
  }
}
