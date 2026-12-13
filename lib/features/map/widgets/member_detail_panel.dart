import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/design/tokens.dart';
import '../../../core/l10n/formatters.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../data/models/circle_member.dart';
import '../../../shared/widgets/app_avatar.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_icon.dart';
import '../../../shared/widgets/battery_indicator.dart';
import '../member_status_text.dart';

/// Sheet content when a member is selected on the map.
class MemberDetailPanel extends StatelessWidget {
  const MemberDetailPanel({
    super.key,
    required this.member,
    required this.isMe,
    required this.fmt,
    required this.onClose,
    required this.onCheckIn,
  });

  final CircleMember member;
  final bool isMe;
  final Formatters fmt;
  final VoidCallback onClose;
  final VoidCallback onCheckIn;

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
              const SizedBox(width: Spacings.sm),
              Expanded(
                child: isMe
                    ? AppButton(
                        label: l10n.checkIn,
                        icon: AppIcons.checkIn,
                        variant: AppButtonVariant.secondary,
                        small: true,
                        onPressed: onCheckIn,
                      )
                    : AppButton(
                        label: l10n.directions,
                        icon: AppIcons.directions,
                        variant: AppButtonVariant.secondary,
                        small: true,
                        onPressed: hasLocation
                            ? () => context.services.backends.actions
                                  .openDirections(member.location!.coordinate)
                            : null,
                      ),
              ),
            ],
          ),
          const SizedBox(height: Spacings.lg),
        ],
      ),
    );
  }
}
