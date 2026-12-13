import '../../data/models/circle_member.dart';

/// What the member row and marker should say about a member's location.
enum MemberPresence {
  /// Live location within the freshness window.
  live,

  /// Location is older than [MemberStatusRules.staleAfter].
  stale,

  /// The member paused sharing with this circle.
  sharingPaused,

  /// No location was ever received.
  noLocation,
}

abstract final class MemberStatusRules {
  /// After this long without an update the location is shown as outdated
  /// (estimated, see MECHANICS.md).
  static const Duration staleAfter = Duration(hours: 1);

  /// Battery at or below this percentage triggers a low-battery alert.
  static const int lowBatteryThreshold = 10;

  /// A member who moved less than this from the previous fix keeps their
  /// "since" time.
  static const double sameSpotMeters = 100;

  static MemberPresence presenceOf(CircleMember member, DateTime now) {
    if (!member.sharingLocation) return MemberPresence.sharingPaused;
    final location = member.location;
    if (location == null) return MemberPresence.noLocation;
    if (now.difference(location.timestamp) > staleAfter) return MemberPresence.stale;
    return MemberPresence.live;
  }

  static bool isLowBattery(int? level) => level != null && level <= lowBatteryThreshold;
}
