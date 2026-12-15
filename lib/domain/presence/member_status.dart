import '../../data/models/circle_member.dart';

enum MemberPresence {
  live,
  stale,
  sharingPaused,
  noLocation,
}

abstract final class MemberStatusRules {
  /// Limite estimado (ver MECHANICS.md).
  static const Duration staleAfter = Duration(hours: 1);

  static const int lowBatteryThreshold = 10;

  /// Deslocamentos menores que este limite mantêm o horário de chegada (`since`) anterior.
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
