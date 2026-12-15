import 'package:flutter/material.dart';

import '../../../core/design/tokens.dart';
import '../../../core/l10n/l10n.dart';
import '../../../data/models/connection_user.dart';
import '../../../domain/connections/user_code.dart';
import '../../../shared/widgets/app_avatar.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_icon.dart';

String connectionRelationshipLabel(
  AppLocalizations l10n,
  ConnectionRelationship relationship,
) => switch (relationship) {
  ConnectionRelationship.none => l10n.connectionsFollow,
  ConnectionRelationship.pendingSent => l10n.connectionsRequested,
  ConnectionRelationship.pendingReceived => l10n.connectionsIncomingRequest,
  ConnectionRelationship.following => l10n.connectionsTabFollowing,
  ConnectionRelationship.followedBy => l10n.connectionsFollowedBy,
  ConnectionRelationship.mutual => l10n.connectionsMutual,
};

ConnectionAction connectionPrimaryAction(ConnectionUser user) {
  if (user.following) return ConnectionAction.unfollow;
  if (user.pending) return ConnectionAction.cancel;
  return ConnectionAction.follow;
}

String connectionPrimaryActionLabel(
  AppLocalizations l10n,
  ConnectionUser user,
) {
  if (user.following) return l10n.connectionsUnfollow;
  if (user.pending) return l10n.connectionsCancelRequest;
  if (user.follower) return l10n.connectionsFollowBack;
  return l10n.connectionsFollow;
}

class ConnectionListItem extends StatelessWidget {
  const ConnectionListItem({
    super.key,
    required this.user,
    required this.onTap,
    required this.onAction,
    this.actionLabel,
    this.actionPrimary,
    this.onReject,
    this.busy = false,
    this.isIncomingRequest = false,
  });

  final ConnectionUser user;
  final VoidCallback onTap;
  final VoidCallback onAction;
  final String? actionLabel;
  final bool? actionPrimary;
  final VoidCallback? onReject;
  final bool busy;
  final bool isIncomingRequest;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final String? normalizedCode = UserCode.normalize(user.userCode);
    final String displayName = user.fullName.isEmpty
        ? l10n.connectionsUserFallbackName
        : user.fullName;
    final String subtitle = connectionRelationshipLabel(
      l10n,
      user.relationship,
    );
    final String label =
        actionLabel ??
        (isIncomingRequest
            ? l10n.connectionsAccept
            : connectionPrimaryActionLabel(l10n, user));
    final bool isPrimary =
        actionPrimary ?? (!user.following && !user.pending);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Spacings.lg,
            vertical: Spacings.md,
          ),
          child: Row(
            children: <Widget>[
              AppAvatar(
                seed: user.id,
                initials: user.initials,
                photoUrl: user.photoUrl,
                size: Sizes.avatarMd,
              ),
              const SizedBox(width: Spacings.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        if (normalizedCode != null)
                          Text(
                            '$normalizedCode - ',
                            style: TextStyles.footnote.copyWith(
                              fontWeight: FontWeights.semibold,
                              color: TextColors.secondary,
                            ),
                          ),
                        Flexible(
                          child: Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyles.bodyStrong,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: Spacings.xxxs),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles.footnote,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Spacings.sm),
              if (isIncomingRequest && onReject != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _RoundActionButton(
                      key: ValueKey<String>('accept-${user.id}'),
                      icon: AppIcons.check,
                      tooltip: l10n.connectionsAccept,
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      onPressed: busy ? null : onAction,
                    ),
                    const SizedBox(width: Spacings.sm),
                    _RoundActionButton(
                      key: ValueKey<String>('reject-${user.id}'),
                      icon: AppIcons.close,
                      tooltip: l10n.connectionsReject,
                      backgroundColor: AppColors.danger,
                      foregroundColor: TextColors.inverse,
                      onPressed: busy ? null : onReject,
                    ),
                  ],
                )
              else
                AppButton(
                  key: ValueKey<String>('action-${user.id}'),
                  label: label,
                  variant: isPrimary
                      ? AppButtonVariant.primary
                      : AppButtonVariant.secondary,
                  small: true,
                  expand: false,
                  loading: busy,
                  onPressed: busy ? null : onAction,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundActionButton extends StatelessWidget {
  const _RoundActionButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onPressed,
  });

  final AppIconData icon;
  final String tooltip;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final bool isPrimaryBrand =
        backgroundColor == AppColors.primary ||
        backgroundColor == BackgroundColors.brand;
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: Opacity(
          opacity: onPressed == null ? Opacities.disabled : 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isPrimaryBrand ? null : backgroundColor,
              gradient: isPrimaryBrand ? BackgroundColors.brandGradient : null,
            ),
            child: Material(
              type: MaterialType.transparency,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onPressed,
                child: SizedBox(
                  width: Heights.buttonSmall,
                  height: Heights.buttonSmall,
                  child: Center(
                    child: AppIcon(
                      icon,
                      size: IconSizes.sm,
                      color: foregroundColor,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
