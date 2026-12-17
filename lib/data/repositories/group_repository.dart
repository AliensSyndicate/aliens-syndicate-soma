import 'dart:typed_data';

import '../models/app_user.dart';
import '../models/group.dart';
import '../models/group_member.dart';
import '../models/connection_profile.dart';
import '../models/member_location.dart';

abstract interface class GroupRepository {
  Stream<List<Group>> watchGroups(String uid);

  /// [viewerUid] é quem observa: a localização de cada membro já chega no nível
  /// que ele permitiu a esse observador (exata, aproximada ou ausente).
  Stream<List<GroupMember>> watchMembers(String groupId, {String? viewerUid});

  Future<Group> createGroup({required String name, required AppUser owner});

  /// Adiciona [person] (precisa ser conexão mútua de [adder]). O membro inicia com o compartilhamento de localização desligado.
  /// Lança `AppErrorCode.notConnected` ou `AppErrorCode.alreadyMember`.
  Future<void> addMember(
    String groupId, {
    required AppUser adder,
    required ConnectionProfile person,
  });

  Future<void> updateGroup(String groupId, {String? name, String? description});

  Future<String> uploadGroupPhoto(String groupId, Uint8List bytes);

  /// O grupo e todos os seus dados são excluídos apenas quando o último membro sai.
  Future<void> leaveGroup(String groupId, String uid);

  /// Qualquer membro pode remover [uid], sem necessidade de aprovação.
  Future<void> removeMember(String groupId, String uid);

  Future<void> setLocationSharing(
    String groupId,
    String uid, {
    required bool enabled,
  });

  Future<void> updateMemberProfile(String groupId, AppUser user);

  /// Publica a localização mais recente; correções mais antigas que a armazenada são rejeitadas (last-writer-wins pelo timestamp da coleta).
  Future<void> publishLocation(
    String groupId,
    String uid,
    MemberLocation location,
  );

  /// Solicita rastreamento em alta frequência até [until] (ou limpa quando nulo).
  Future<void> setLiveWatch(String groupId, String uid, {DateTime? until});
}
