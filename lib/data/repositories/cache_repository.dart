import '../models/circle.dart';
import '../models/circle_member.dart';

/// Last data seen from the cloud, kept on device so the map opens offline.
abstract interface class CacheRepository {
  List<Circle> circles(String uid);

  Future<void> saveCircles(String uid, List<Circle> circles);

  List<CircleMember> members(String circleId);

  Future<void> saveMembers(String circleId, List<CircleMember> members);

  Future<void> clear();
}
