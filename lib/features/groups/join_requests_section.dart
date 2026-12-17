import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../data/models/group_invite.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/section_header.dart';

/// Pedidos pendentes de entrada no grupo. Qualquer membro aprova ou recusa.
class JoinRequestsSection extends StatefulWidget {
  const JoinRequestsSection({super.key, required this.groupId});

  final String groupId;

  @override
  State<JoinRequestsSection> createState() => _JoinRequestsSectionState();
}

class _JoinRequestsSectionState extends State<JoinRequestsSection> {
  Stream<List<JoinRequest>>? _requests;
  final Set<String> _busy = <String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _requests ??= context.services.groups.watchJoinRequests(widget.groupId);
  }

  Future<void> _decide(JoinRequest r, {required bool approve}) async {
    final AppLocalizations l10n = context.l10n;
    setState(() => _busy.add(r.uid));
    try {
      await context.services.groups.decideJoinRequest(
        widget.groupId,
        r.uid,
        approve: approve,
      );
      if (mounted) {
        showAppSnack(
          context,
          approve ? l10n.joinRequestApproved(r.firstName) : l10n.joinRequestRejected,
        );
      }
    } on Object catch (e) {
      if (mounted) showAppSnack(context, l10n.errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy.remove(r.uid));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return StreamBuilder<List<JoinRequest>>(
      stream: _requests,
      builder: (BuildContext context, AsyncSnapshot<List<JoinRequest>> s) {
        final List<JoinRequest> pending = s.data ?? const <JoinRequest>[];
        if (pending.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(left: Spacings.lg),
              child: SectionHeader(l10n.joinRequestsHeader),
            ),
            for (final JoinRequest r in pending)
              AppListTile(
                key: ValueKey<String>('join-request-${r.uid}'),
                leading: AppAvatar(
                  seed: r.uid,
                  initials: r.initials,
                  photoUrl: r.photoUrl,
                  size: Sizes.avatarSm,
                ),
                title: r.fullName,
                subtitle: l10n.joinNoSharingNote,
                showDivider: false,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    AppButton(
                      key: ValueKey<String>('reject-${r.uid}'),
                      label: l10n.joinRequestReject,
                      variant: AppButtonVariant.text,
                      expand: false,
                      small: true,
                      onPressed: _busy.contains(r.uid)
                          ? null
                          : () => _decide(r, approve: false),
                    ),
                    const SizedBox(width: Spacings.xs),
                    AppButton(
                      key: ValueKey<String>('approve-${r.uid}'),
                      label: l10n.joinRequestApprove,
                      expand: false,
                      small: true,
                      loading: _busy.contains(r.uid),
                      onPressed: () => _decide(r, approve: true),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
