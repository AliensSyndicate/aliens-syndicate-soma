import 'dart:typed_data';

import '../models/app_user.dart';
import '../models/circle.dart';
import '../models/circle_member.dart';
import '../models/connection_profile.dart';
import '../models/member_location.dart';

abstract interface class CircleRepository {
  Stream<List<Circle>> watchCircles(String uid);

  Stream<List<CircleMember>> watchMembers(String circleId);

  Future<Circle> createCircle({
    required String name,
    required AppUser owner,
  });

  /// Adiciona [person] (precisa ser conexão mútua de [adder]). O membro inicia com o compartilhamento de localização desligado.
  /// Lança `AppErrorCode.notConnected` ou `AppErrorCode.alreadyMember`.
  Future<void> addMember(
    String circleId, {
    required AppUser adder,
    required ConnectionProfile person,
  });

  Future<void> updateGroup(
    String circleId, {
    String? name,
    String? description,
  });

  Future<String> uploadGroupPhoto(String circleId, Uint8List bytes);

  /// O grupo e todos os seus dados são excluídos apenas quando o último membro sai.
  Future<void> leaveCircle(String circleId, String uid);

  /// Qualquer membro pode remover [uid], sem necessidade de aprovação.
  Future<void> removeMember(String circleId, String uid);

  Future<void> setLocationSharing(
    String circleId,
    String uid, {
    required bool enabled,
  });

  Future<void> updateMemberProfile(String circleId, AppUser user);

  /// Publica a localização mais recente; correções mais antigas que a armazenada são rejeitadas (last-writer-wins pelo timestamp da coleta).
  Future<void> publishLocation(
    String circleId,
    String uid,
    MemberLocation location,
  );

  /// Solicita rastreamento em alta frequência até [until] (ou limpa quando nulo).
  Future<void> setLiveWatch(String circleId, String uid, {DateTime? until});
}
