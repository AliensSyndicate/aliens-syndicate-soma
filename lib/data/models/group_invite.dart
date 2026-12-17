import '../../core/utils/map_reader.dart';

enum InviteState { active, expired, revoked }

/// Convite listado para os membros. O link em si não é guardado em lugar
/// nenhum: só existe na tela de quem o criou, no momento da criação.
class GroupInvite {
  const GroupInvite({
    required this.id,
    required this.groupId,
    required this.createdBy,
    required this.createdAt,
    required this.expiresAt,
    this.revokedAt,
  });

  final String id;
  final String groupId;
  final String createdBy;
  final DateTime createdAt;
  final DateTime expiresAt;
  final DateTime? revokedAt;

  InviteState stateAt(DateTime now) {
    if (revokedAt != null) return InviteState.revoked;
    if (!now.isBefore(expiresAt)) return InviteState.expired;
    return InviteState.active;
  }

  static GroupInvite fromMap(String id, Map<String, dynamic> map) => GroupInvite(
    id: id,
    groupId: map.str('groupId'),
    createdBy: map.str('createdBy'),
    createdAt: map.time('createdAt'),
    expiresAt: map.time('expiresAt'),
    revokedAt: map.timeOrNull('revokedAt'),
  );
}

/// Resultado de criar um convite: o único momento em que o token existe em claro.
class CreatedInvite {
  const CreatedInvite({
    required this.token,
    required this.inviteId,
    required this.expiresAt,
  });

  final String token;
  final String inviteId;
  final DateTime expiresAt;
}

/// O que quem tem o link vê do grupo antes de pedir para entrar.
class InvitePreview {
  const InvitePreview({
    required this.groupName,
    this.photoUrl,
    required this.memberCount,
    required this.full,
    required this.inviterName,
    required this.expiresAt,
    required this.alreadyMember,
    required this.pending,
    this.autoJoin = false,
  });

  final String groupName;
  final String? photoUrl;
  final int memberCount;
  final bool full;
  final String inviterName;
  final DateTime expiresAt;
  final bool alreadyMember;
  final bool pending;

  /// Grupo Plus: o link já autoriza a entrada (sem aprovação de membros).
  final bool autoJoin;

  static InvitePreview fromMap(Map<String, dynamic> map) => InvitePreview(
    groupName: map.str('groupName'),
    photoUrl: map.strOrNull('photoUrl'),
    memberCount: map.intOrNull('memberCount') ?? 0,
    full: map.boolean('full'),
    inviterName: map.str('inviterName'),
    expiresAt: map.time('expiresAt'),
    alreadyMember: map.boolean('alreadyMember'),
    pending: map.boolean('pending'),
    autoJoin: map.boolean('autoJoin'),
  );
}

enum JoinRequestStatus { pending, approved, rejected }

class JoinRequest {
  const JoinRequest({
    required this.groupId,
    required this.uid,
    required this.firstName,
    required this.lastName,
    this.photoUrl,
    required this.status,
    required this.createdAt,
  });

  final String groupId;
  final String uid;
  final String firstName;
  final String lastName;
  final String? photoUrl;
  final JoinRequestStatus status;
  final DateTime createdAt;

  String get fullName => '$firstName $lastName'.trim();

  String get initials {
    final String a = firstName.isNotEmpty ? firstName[0] : '';
    final String b = lastName.isNotEmpty ? lastName[0] : '';
    final String value = (a + b).toUpperCase();
    return value.isEmpty ? '?' : value;
  }

  static JoinRequest fromMap(Map<String, dynamic> map) => JoinRequest(
    groupId: map.str('groupId'),
    uid: map.str('uid'),
    firstName: map.str('firstName'),
    lastName: map.str('lastName'),
    photoUrl: map.strOrNull('photoUrl'),
    status: JoinRequestStatus.values.firstWhere(
      (JoinRequestStatus s) => s.name == map.strOrNull('status'),
      orElse: () => JoinRequestStatus.pending,
    ),
    createdAt: map.time('createdAt'),
  );
}
