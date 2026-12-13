import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../core/navigation/app_routes.dart';
import '../../domain/membership/membership_rules.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/premium_badge.dart';
import '../../shared/widgets/section_header.dart';
import '../circles/circle_controller.dart';
import '../home/home_controller.dart';
import 'safety_controller.dart';

/// Safety hub: SOS, emergency contacts and crash detection.
class SafetyTab extends StatelessWidget {
  const SafetyTab({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SafetyController safety = context.services.safety;
    final CircleController circles = context.services.circles;
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[safety, circles]),
      builder: (BuildContext context, _) {
        final bool crashUnlocked = MembershipRules.allows(circles.tier, PremiumFeature.crashDetection);
        return Scaffold(
          appBar: AppBar(title: Text(l10n.safetyTitle, style: TextStyles.subtitle)),
          body: ListView(
            children: <Widget>[
              AppCard(
                key: const ValueKey<String>('safety-sos-card'),
                color: BackgroundColors.sosSoft,
                onTap: () => Navigator.of(context).pushNamed(AppRoutes.sos),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: Sizes.sosFloatingButton,
                      height: Sizes.sosFloatingButton,
                      decoration: const BoxDecoration(color: BackgroundColors.sos, shape: BoxShape.circle),
                      child: const Center(child: AppIcon(AppIcons.sos, color: TextColors.inverse)),
                    ),
                    const SizedBox(width: Spacings.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(l10n.sosCardTitle, style: TextStyles.subtitle),
                          const SizedBox(height: Spacings.xxs),
                          Text(l10n.sosCardBody, style: TextStyles.footnote),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SectionHeader(l10n.safetyFeatures),
              AppListTile(
                leadingIcon: AppIcons.contacts,
                title: l10n.emergencyContacts,
                subtitle: l10n.emergencyContactsCount(safety.contacts.length),
                showChevron: true,
                onTap: () => Navigator.of(context).pushNamed(AppRoutes.emergencyContacts),
              ),
              AppListTile(
                leadingIcon: AppIcons.crash,
                title: l10n.crashDetection,
                subtitle: crashUnlocked ? l10n.crashDetectionUnavailable : l10n.crashDetectionBody,
                trailing: crashUnlocked
                    ? null
                    : PremiumBadge(
                        tier: MembershipRules.requiredTier(PremiumFeature.crashDetection),
                        label: l10n.tierSilver,
                      ),
                onTap: crashUnlocked ? null : () => context.services.home.selectTab(HomeTab.membership),
              ),
              AppListTile(
                leadingIcon: AppIcons.driveDetection,
                title: l10n.driveDetection,
                subtitle: l10n.driveDetectionBody,
                showChevron: true,
                onTap: () => Navigator.of(context).pushNamed(AppRoutes.driveDetection),
              ),
            ],
          ),
        );
      },
    );
  }
}
