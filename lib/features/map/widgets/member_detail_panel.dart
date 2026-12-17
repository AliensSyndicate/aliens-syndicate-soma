import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../app/app_services.dart';
import '../../../domain/follow/trip_follow.dart';
import '../../../core/design/tokens.dart';
import '../../../core/l10n/error_messages.dart';
import '../../../core/l10n/formatters.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../data/models/group_member.dart';
import '../../../data/models/member_location.dart';
import '../../../domain/presence/member_status.dart';
import '../../../shared/widgets/feedback_views.dart';
import '../../../shared/widgets/app_avatar.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_icon.dart';
import '../../../shared/widgets/battery_indicator.dart';
import '../member_status_text.dart';

class MemberDetailPanel extends StatelessWidget {
  const MemberDetailPanel({
    super.key,
    required this.member,
    required this.isMe,
    required this.fmt,
    required this.onClose,
  });

  final GroupMember member;
  final bool isMe;
  final Formatters fmt;
  final VoidCallback onClose;

  /// Abre o app de mapas externo na última posição válida; avisa se estiver
  /// desatualizada (falha de GPS/rede) para ninguém tratá-la como atual.
  void _openRoute(BuildContext context, AppLocalizations l10n) {
    final MemberLocation location = member.location!;
    final DateTime now = DateTime.now();
    if (MemberStatusRules.presenceOf(member, now) == MemberPresence.stale) {
      showAppSnack(
        context,
        l10n.routeStaleWarning(fmt.time(location.timestamp)),
      );
    }
    context.services.backends.actions.openDirections(location.coordinate);
  }

  /// "Cheguei bem": avisa os outros membros dos grupos (sem enviar localização).
  Future<void> _arrivedSafe(BuildContext context, AppLocalizations l10n) async {
    try {
      await context.services.backends.push.sendArrivedSafe();
      if (context.mounted) showAppSnack(context, l10n.arrivedSafeSent);
    } on Object catch (e) {
      if (context.mounted) showAppSnack(context, l10n.errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final MemberStatusText status = MemberStatusText.of(
      member,
      l10n,
      fmt,
      DateTime.now(),
    );
    final bool hasLocation = member.location != null && member.sharingLocation;
    return Padding(
      key: ValueKey<String>('member-detail-${member.uid}'),
      padding: Paddings.screen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              IconButton(
                onPressed: onClose,
                icon: const AppIcon(AppIcons.back),
              ),
              const Spacer(),
              if (member.location?.batteryLevel != null)
                BatteryIndicator(
                  level: member.location!.batteryLevel,
                  charging: member.location!.isCharging,
                  label: fmt.percent(member.location!.batteryLevel!),
                ),
            ],
          ),
          Row(
            children: <Widget>[
              AppAvatar(
                seed: member.uid,
                initials: member.initials,
                photoUrl: member.photoUrl,
                size: Sizes.avatarLg,
              ),
              const SizedBox(width: Spacings.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      isMe ? l10n.memberYou(member.firstName) : member.fullName,
                      style: TextStyles.title,
                    ),
                    const SizedBox(height: Spacings.xxs),
                    Text(status.primary, style: TextStyles.body),
                    if (status.secondary != null)
                      Text(status.secondary!, style: TextStyles.footnote),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Spacings.lg),
          Row(
            children: <Widget>[
              Expanded(
                child: AppButton(
                  key: const ValueKey<String>('member-history'),
                  label: l10n.history,
                  icon: AppIcons.history,
                  variant: AppButtonVariant.secondary,
                  small: true,
                  onPressed: () => Navigator.of(context).pushNamed(
                    AppRoutes.memberHistory,
                    arguments: MemberHistoryArgs(member.uid),
                  ),
                ),
              ),
              if (isMe) ...<Widget>[
                const SizedBox(width: Spacings.sm),
                Expanded(
                  child: AppButton(
                    key: const ValueKey<String>('arrived-safe'),
                    label: l10n.arrivedSafe,
                    icon: AppIcons.check,
                    variant: AppButtonVariant.secondary,
                    small: true,
                    onPressed: () => _arrivedSafe(context, l10n),
                  ),
                ),
              ],
              if (!isMe) ...<Widget>[
                const SizedBox(width: Spacings.sm),
                Expanded(
                  child: AppButton(
                    label: l10n.directions,
                    icon: AppIcons.directions,
                    variant: AppButtonVariant.secondary,
                    small: true,
                    onPressed: hasLocation
                        ? () => _openRoute(context, l10n)
                        : null,
                  ),
                ),
              ],
            ],
          ),
          if (!isMe) _followRow(context, l10n),
          const SizedBox(height: Spacings.lg),
        ],
      ),
    );
  }

  /// "Acompanhar" (Plus): pedir para acompanhar a viagem desta pessoa, que
  /// precisa aceitar. Tocar de novo cancela o pedido ou encerra o acompanhamento.
  Widget _followRow(BuildContext context, AppLocalizations l10n) {
    final AppServices services = context.services;
    final String? groupId = services.groups.activeGroup?.id;
    if (groupId == null || !services.groups.isPlusActive(groupId)) {
      return const SizedBox.shrink();
    }
    return ListenableBuilder(
      listenable: services.follow,
      builder: (BuildContext context, _) {
        final TripFollow? f = services.follow.mineFor(member.uid);
        final bool granted = f != null && f.isGranted(DateTime.now());
        final bool pending = f != null && f.isPending;
        final String label = granted
            ? l10n.followFollowing
            : pending
            ? l10n.followRequested
            : l10n.followAsk;
        return Padding(
          padding: const EdgeInsets.only(top: Spacings.sm),
          child: Row(
            children: <Widget>[
              Expanded(
                child: AppButton(
                  key: const ValueKey<String>('member-follow'),
                  label: label,
                  icon: AppIcons.route,
                  variant: AppButtonVariant.secondary,
                  small: true,
                  onPressed: () async {
                    try {
                      if (f == null) {
                        await services.follow.request(member.uid);
                        if (context.mounted) {
                          showAppSnack(context, l10n.followSent(member.firstName));
                        }
                      } else {
                        await services.follow.end(f);
                      }
                    } on Object catch (e) {
                      if (context.mounted) {
                        showAppSnack(context, l10n.errorMessage(e));
                      }
                    }
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
