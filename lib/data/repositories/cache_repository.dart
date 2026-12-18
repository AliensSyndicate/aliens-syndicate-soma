import '../models/app_user.dart';
import '../models/group.dart';
import '../models/group_member.dart';
import '../models/member_location.dart';

abstract interface class CacheRepository {
  AppUser? user(String uid);

  Future<void> saveUser(AppUser user);

  List<Group> groups(String uid);

  Future<void> saveGroups(String uid, List<Group> groups);

  List<GroupMember> members(String groupId);

  Future<void> saveMembers(String groupId, List<GroupMember> members);

  /// Última posição do próprio usuário em [groupId], mantida mesmo com o compartilhamento pausado para desenhar o pino após reiniciar.
  MemberLocation? ownLocation(String groupId);

  Future<void> saveOwnLocation(String groupId, MemberLocation location);

  /// Viagem em Modo Destino em andamento (só neste aparelho, por pessoa).
  Map<String, dynamic>? activeTrip(String uid);

  Future<void> saveActiveTrip(String uid, Map<String, dynamic>? trip);

  /// Agendas de compartilhamento (só neste aparelho, por pessoa).
  List<Map<String, dynamic>> schedules(String uid);

  Future<void> saveSchedules(String uid, List<Map<String, dynamic>> schedules);

  Future<void> clear();
}
