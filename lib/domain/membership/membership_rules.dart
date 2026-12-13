import '../../data/models/membership_tier.dart';

/// Premium features that can be gated by tier.
enum PremiumFeature {
  unlimitedPlaceAlerts,
  extendedHistory,
  crashDetection,
  driverReports,
  sosWithEmergencyContacts,
}

/// Free versus premium limits. Values are estimates of the reference app's
/// public plan descriptions (see MECHANICS.md) and live in one place so the
/// owner can change them.
abstract final class MembershipRules {
  /// Places that may have arrival/departure alerts on the free tier.
  static const int freePlaceAlertLimit = 2;

  static int historyDays(MembershipTier tier) => switch (tier) {
        MembershipTier.free => 2,
        MembershipTier.silver => 7,
        MembershipTier.gold => 30,
        MembershipTier.platinum => 30,
      };

  static int? placeAlertLimit(MembershipTier tier) =>
      tier == MembershipTier.free ? freePlaceAlertLimit : null;

  static MembershipTier requiredTier(PremiumFeature feature) => switch (feature) {
        PremiumFeature.unlimitedPlaceAlerts => MembershipTier.silver,
        PremiumFeature.extendedHistory => MembershipTier.silver,
        PremiumFeature.crashDetection => MembershipTier.silver,
        PremiumFeature.driverReports => MembershipTier.gold,
        PremiumFeature.sosWithEmergencyContacts => MembershipTier.free,
      };

  static bool allows(MembershipTier tier, PremiumFeature feature) =>
      tier.isAtLeast(requiredTier(feature));

  /// Features listed on each plan card, in display order.
  static const List<PremiumFeature> planFeatures = <PremiumFeature>[
    PremiumFeature.unlimitedPlaceAlerts,
    PremiumFeature.extendedHistory,
    PremiumFeature.crashDetection,
    PremiumFeature.driverReports,
    PremiumFeature.sosWithEmergencyContacts,
  ];
}
