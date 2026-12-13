/// Subscription tiers. Purchases are not wired to a store in this version;
/// the tier is read from the user's cloud profile.
enum MembershipTier {
  free,
  silver,
  gold,
  platinum;

  static MembershipTier parse(String? value) => MembershipTier.values.firstWhere(
        (MembershipTier t) => t.name == value,
        orElse: () => MembershipTier.free,
      );

  bool isAtLeast(MembershipTier other) => index >= other.index;
}
