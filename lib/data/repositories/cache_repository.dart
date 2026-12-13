import '../models/circle.dart';
import '../models/circle_member.dart';
import '../models/member_location.dart';

/// Last data seen from the cloud, kept on device so the map opens offline.
abstract interface class CacheRepository {
  List<Circle> circles(String uid);

  Future<void> saveCircles(String uid, List<Circle> circles);

  List<CircleMember> members(String circleId);

  Future<void> saveMembers(String circleId, List<CircleMember> members);

  /// The person's own last published location in [circleId], kept while
  /// sharing is paused so their own pin can still be drawn after a restart.
  MemberLocation? ownLocation(String circleId);

  Future<void> saveOwnLocation(String circleId, MemberLocation location);

  Future<void> clear();
}
