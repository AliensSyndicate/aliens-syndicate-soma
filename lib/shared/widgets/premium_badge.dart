import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import '../../data/models/membership_tier.dart';
import 'app_icon.dart';

Color tierColor(MembershipTier tier) => switch (tier) {
      MembershipTier.free => AppColors.tierFree,
      MembershipTier.silver => AppColors.tierSilver,
      MembershipTier.gold => AppColors.tierGold,
      MembershipTier.platinum => AppColors.tierPlatinum,
    };

/// Small crown + tier name shown next to premium features.
class PremiumBadge extends StatelessWidget {
  const PremiumBadge({super.key, required this.tier, required this.label});

  final MembershipTier tier;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: Paddings.badge,
        decoration: BoxDecoration(
          color: tierColor(tier).withValues(alpha: Opacities.placeFill),
          borderRadius: Radii.badge,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AppIcon(AppIcons.crown, size: IconSizes.xs, color: tierColor(tier)),
            const SizedBox(width: Spacings.xxs),
            Text(label, style: TextStyles.micro.copyWith(color: tierColor(tier))),
          ],
        ),
      );
}
