import 'package:flutter/material.dart';

import '../../../core/design/tokens.dart';
import '../../../core/l10n/formatters.dart';
import '../../../core/l10n/l10n.dart';
import '../../../data/models/circle_member.dart';
import '../../../domain/presence/member_status.dart';
import '../../../shared/widgets/app_avatar.dart';
import '../../../shared/widgets/app_list_tile.dart';
import '../../../shared/widgets/battery_indicator.dart';
import '../member_status_text.dart';

/// One person in the People list.
class MemberRow extends StatelessWidget {
  const MemberRow({
    super.key,
    required this.member,
    required this.isMe,
    required this.fmt,
    required this.now,
    required this.onTap,
  });

  final CircleMember member;
  final bool isMe;
  final Formatters fmt;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final MemberStatusText status = MemberStatusText.of(member, l10n, fmt, now);
    final bool stale =
        MemberStatusRules.presenceOf(member, now) != MemberPresence.live;
    final String name = isMe
        ? l10n.memberYou(member.firstName)
        : member.fullName;
    return AppListTile(
      key: ValueKey<String>('people-row-${member.uid}'),
      onTap: onTap,
      leading: AppAvatar(
        seed: member.uid,
        initials: member.initials,
        photoUrl: member.photoUrl,
        size: Sizes.avatarMd,
        dimmed: stale,
      ),
      title: name,
      // Always two lines, even without a second one: so a status change
      // (e.g. pausing sharing) never resizes the row and shifts the list or
      // the sheet around it.
      subtitle: '${status.primary}\n${status.secondary ?? ''}',
      trailing: member.location?.batteryLevel == null
          ? null
          : BatteryIndicator(
              key: ValueKey<String>('battery-${member.uid}'),
              level: member.location!.batteryLevel,
              charging: member.location!.isCharging,
              label: fmt.percent(member.location!.batteryLevel!),
            ),
    );
  }
}
