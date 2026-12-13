/// Role a member picks for themselves when joining a circle.
enum MemberRole {
  mom,
  dad,
  son,
  daughter,
  grandparent,
  partner,
  friend,
  other;

  static MemberRole parse(String? value) => MemberRole.values.firstWhere(
        (MemberRole r) => r.name == value,
        orElse: () => MemberRole.other,
      );
}
