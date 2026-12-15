import '../models/app_user.dart';
import '../models/circle.dart';
import '../models/circle_member.dart';
import '../models/member_location.dart';

abstract interface class CacheRepository {
  AppUser? user(String uid);

  Future<void> saveUser(AppUser user);

  List<Circle> circles(String uid);

  Future<void> saveCircles(String uid, List<Circle> circles);

  List<CircleMember> members(String circleId);

  Future<void> saveMembers(String circleId, List<CircleMember> members);

  /// Última posição do próprio usuário em [circleId], mantida mesmo com o compartilhamento pausado para desenhar o pino após reiniciar.
  MemberLocation? ownLocation(String circleId);

  Future<void> saveOwnLocation(String circleId, MemberLocation location);

  Future<void> clear();
}
