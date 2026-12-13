import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/errors/app_exception.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../data/models/membership_tier.dart';
import '../../domain/membership/membership_rules.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_dialog.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/premium_badge.dart';
import '../../shared/widgets/segmented_tabs.dart';
import '../circles/circle_controller.dart';

String tierName(AppLocalizations l10n, MembershipTier tier) => switch (tier) {
      MembershipTier.free => l10n.tierFree,
      MembershipTier.silver => l10n.tierSilver,
      MembershipTier.gold => l10n.tierGold,
      MembershipTier.platinum => l10n.tierPlatinum,
    };

String featureName(AppLocalizations l10n, PremiumFeature f, MembershipTier tier) => switch (f) {
      PremiumFeature.unlimitedPlaceAlerts => MembershipRules.placeAlertLimit(tier) == null
          ? l10n.featureUnlimitedPlaceAlerts
          : l10n.featurePlaceAlertsLimited(MembershipRules.placeAlertLimit(tier)!),
      PremiumFeature.extendedHistory => l10n.featureHistoryDays(MembershipRules.historyDays(tier)),
      PremiumFeature.crashDetection => l10n.featureCrashDetection,
      PremiumFeature.driverReports => l10n.featureDriverReports,
      PremiumFeature.sosWithEmergencyContacts => l10n.featureSos,
    };

/// Plan comparison. Store purchases are not connected in this version.
class MembershipTab extends StatefulWidget {
  const MembershipTab({super.key});

  @override
  State<MembershipTab> createState() => _MembershipTabState();
}

class _MembershipTabState extends State<MembershipTab> {
  static const List<MembershipTier> _plans = <MembershipTier>[
    MembershipTier.silver,
    MembershipTier.gold,
    MembershipTier.platinum,
  ];
  int _index = 1;

  Future<void> _subscribe() async {
    final AppLocalizations l10n = context.l10n;
    await showInfoDialog(
      context,
      title: l10n.purchaseTitle,
      message: l10n.errorMessage(const AppException(AppErrorCode.purchaseUnavailable)),
      okLabel: l10n.actionOk,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final CircleController circles = context.services.circles;
    return ListenableBuilder(
      listenable: circles,
      builder: (BuildContext context, _) {
        final MembershipTier plan = _plans[_index];
        final MembershipTier current = circles.tier;
        return Scaffold(
          appBar: AppBar(title: Text(l10n.membershipTitle, style: TextStyles.subtitle)),
          body: ListView(
            padding: Paddings.screenAll,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Text(l10n.currentPlan, style: TextStyles.footnote),
                  const SizedBox(width: Spacings.xs),
                  PremiumBadge(tier: current, label: tierName(l10n, current)),
                ],
              ),
              const SizedBox(height: Spacings.lg),
              SegmentedTabs(
                labels: _plans.map((MembershipTier t) => tierName(l10n, t)).toList(),
                selected: _index,
                onChanged: (int i) => setState(() => _index = i),
              ),
              const SizedBox(height: Spacings.lg),
              AppCard(
                margin: Margins.none,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Container(
                      height: Heights.planCardHeader,
                      decoration: BoxDecoration(
                        color: tierColor(plan).withValues(alpha: Opacities.placeFill),
                        borderRadius: Radii.card,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          AppIcon(AppIcons.crown, size: IconSizes.xl, color: tierColor(plan)),
                          const SizedBox(height: Spacings.xs),
                          Text(tierName(l10n, plan), style: TextStyles.headline),
                        ],
                      ),
                    ),
                    const SizedBox(height: Spacings.lg),
                    for (final PremiumFeature f in MembershipRules.planFeatures)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: Spacings.xs),
                        child: Row(
                          children: <Widget>[
                            AppIcon(
                              MembershipRules.allows(plan, f) ? AppIcons.checkCircle : AppIcons.close,
                              size: IconSizes.sm,
                              color: MembershipRules.allows(plan, f) ? AppColors.success : TextColors.disabled,
                            ),
                            const SizedBox(width: Spacings.sm),
                            Expanded(
                              child: Text(
                                featureName(l10n, f, plan),
                                style: TextStyles.body.copyWith(
                                  color: MembershipRules.allows(plan, f) ? TextColors.primary : TextColors.tertiary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: Spacings.lg),
                    AppButton(
                      label: current.isAtLeast(plan) ? l10n.planIncluded : l10n.upgradeTo(tierName(l10n, plan)),
                      onPressed: current.isAtLeast(plan) ? null : _subscribe,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Spacings.md),
              Text(l10n.membershipNote, style: TextStyles.caption, textAlign: TextAlign.center),
            ],
          ),
        );
      },
    );
  }
}
