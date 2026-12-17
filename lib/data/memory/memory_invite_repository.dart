import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import '../../core/errors/app_exception.dart';
import '../models/app_user.dart';
import '../models/group.dart';
import '../models/group_invite.dart';
import '../models/group_member.dart';
import '../repositories/invite_repository.dart';
import 'memory_group_repository.dart';
import 'memory_user_repository.dart';

/// Espelha as regras da Cloud Function `invites` para testes e modo sem Firebase:
/// só o hash do token é guardado, entrar exige aprovação e a capacidade é
/// revalidada na aprovação.
class MemoryInviteRepository implements InviteRepository {
  MemoryInviteRepository({
    required this.groups,
    required this.users,
    required this.uid,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final MemoryGroupRepository groups;
  final MemoryUserRepository users;
  final String? Function() uid;
  final DateTime Function() _clock;

  /// Capacidade contratada por grupo (Plus); sem entrada vale o limite gratuito.
  final Map<String, int> capacity = <String, int>{};

  /// Titular de cada grupo Plus (grupo comum não tem entrada).
  final Map<String, String> payers = <String, String>{};

  void _assertCanManage(Group g, String me) {
    if (!g.hasMember(me)) throw const AppException(AppErrorCode.permissionDenied);
    final String? payer = payers[g.id];
    if (payer != null && payer != me) {
      throw const AppException(AppErrorCode.notGroupAdmin);
    }
  }

  static const Duration defaultTtl = Duration(days: 7);
  static const Duration maxTtl = Duration(days: 30);
  static const int maxActiveInvites = 10;

  final Map<String, GroupInvite> _invites = <String, GroupInvite>{};
  final Map<String, JoinRequest> _requests = <String, JoinRequest>{};
  final StreamController<void> _changes = StreamController<void>.broadcast();

  static String hash(String token) => sha256.convert(utf8.encode(token)).toString();

  static String newToken() {
    final Random r = Random.secure();
    return base64Url
        .encode(List<int>.generate(32, (_) => r.nextInt(256)))
        .replaceAll('=', '');
  }

  /// Só para testes: age em nome de outra pessoa (o servidor real usa a sessão).
  String? actAs;

  String _me() {
    final String? id = actAs ?? uid();
    if (id == null) throw const AppException(AppErrorCode.permissionDenied);
    return id;
  }

  Group _group(String groupId) {
    final Group? g = groups.groups[groupId];
    if (g == null) throw const AppException(AppErrorCode.groupUnavailable);
    return g;
  }

  int _capacityOf(String groupId) => capacity[groupId] ?? Group.maxMembers;

  GroupInvite _validInvite(String token) {
    final GroupInvite? invite = _invites[hash(token)];
    if (invite == null) throw const AppException(AppErrorCode.inviteInvalid);
    switch (invite.stateAt(_clock())) {
      case InviteState.revoked:
        throw const AppException(AppErrorCode.inviteRevoked);
      case InviteState.expired:
        throw const AppException(AppErrorCode.inviteExpired);
      case InviteState.active:
        return invite;
    }
  }

  @override
  Future<CreatedInvite> createInvite(String groupId, {Duration? ttl}) async {
    final String me = _me();
    final Group g = _group(groupId);
    _assertCanManage(g, me);
    final DateTime now = _clock();
    final int active = _invites.values
        .where((GroupInvite i) => i.groupId == groupId && i.stateAt(now) == InviteState.active)
        .length;
    if (active >= maxActiveInvites) {
      throw const AppException(AppErrorCode.tooManyRequests);
    }
    Duration wanted = ttl ?? defaultTtl;
    if (wanted > maxTtl) wanted = maxTtl;
    if (wanted < const Duration(hours: 1)) wanted = const Duration(hours: 1);
    final String token = newToken();
    final String id = hash(token);
    _invites[id] = GroupInvite(
      id: id,
      groupId: groupId,
      createdBy: me,
      createdAt: now,
      expiresAt: now.add(wanted),
    );
    _changes.add(null);
    return CreatedInvite(token: token, inviteId: id, expiresAt: now.add(wanted));
  }

  @override
  Future<void> revokeInvite(String groupId, String inviteId) async {
    final String me = _me();
    _assertCanManage(_group(groupId), me);
    final GroupInvite? i = _invites[inviteId];
    if (i == null || i.groupId != groupId) {
      throw const AppException(AppErrorCode.inviteInvalid);
    }
    if (i.revokedAt != null) return;
    _invites[inviteId] = GroupInvite(
      id: i.id,
      groupId: i.groupId,
      createdBy: i.createdBy,
      createdAt: i.createdAt,
      expiresAt: i.expiresAt,
      revokedAt: _clock(),
    );
    _changes.add(null);
  }

  @override
  Stream<List<GroupInvite>> watchInvites(String groupId) async* {
    List<GroupInvite> now() =>
        _invites.values.where((GroupInvite i) => i.groupId == groupId).toList()
          ..sort((GroupInvite a, GroupInvite b) => b.createdAt.compareTo(a.createdAt));
    yield now();
    yield* _changes.stream.map((_) => now());
  }

  @override
  Future<InvitePreview> preview(String token) async {
    final String me = _me();
    final GroupInvite invite = _validInvite(token);
    final Group g = _group(invite.groupId);
    final AppUser? inviter = users.users[invite.createdBy];
    return InvitePreview(
      groupName: g.name,
      photoUrl: g.photoUrl,
      memberCount: g.memberIds.length,
      full: g.memberIds.length >= _capacityOf(g.id),
      inviterName: inviter?.firstName ?? '',
      expiresAt: invite.expiresAt,
      alreadyMember: g.hasMember(me),
      autoJoin: payers.containsKey(g.id),
      pending: _requests['${g.id}_$me']?.status == JoinRequestStatus.pending,
    );
  }

  @override
  Future<JoinRequestStatus> requestJoin(String token) async {
    final String me = _me();
    final GroupInvite invite = _validInvite(token);
    final Group g = _group(invite.groupId);
    if (g.hasMember(me)) throw const AppException(AppErrorCode.alreadyMember);
    if (g.memberIds.length >= _capacityOf(g.id)) {
      throw const AppException(AppErrorCode.groupFull);
    }
    final String key = '${g.id}_$me';
    final JoinRequest? prev = _requests[key];
    if (prev != null && prev.status == JoinRequestStatus.pending) {
      return JoinRequestStatus.pending;
    }
    if (prev != null && prev.status == JoinRequestStatus.rejected) {
      throw const AppException(AppErrorCode.requestRejected);
    }
    final AppUser? profile = users.users[me];
    if (payers.containsKey(g.id)) {
      // Grupo Plus: o link já é a autorização do titular.
      groups.seedMember(
        GroupMember(
          uid: me,
          groupId: g.id,
          firstName: profile?.firstName ?? '',
          lastName: profile?.lastName ?? '',
          photoUrl: profile?.photoUrl,
          sharingLocation: false,
          joinedAt: _clock(),
        ),
      );
      _requests[key] = JoinRequest(
        groupId: g.id,
        uid: me,
        firstName: profile?.firstName ?? '',
        lastName: profile?.lastName ?? '',
        photoUrl: profile?.photoUrl,
        status: JoinRequestStatus.approved,
        createdAt: _clock(),
      );
      _changes.add(null);
      return JoinRequestStatus.approved;
    }
    _requests[key] = JoinRequest(
      groupId: g.id,
      uid: me,
      firstName: profile?.firstName ?? '',
      lastName: profile?.lastName ?? '',
      photoUrl: profile?.photoUrl,
      status: JoinRequestStatus.pending,
      createdAt: _clock(),
    );
    _changes.add(null);
    return JoinRequestStatus.pending;
  }

  @override
  Future<void> cancelRequest(String token) async {
    final GroupInvite? invite = _invites[hash(token)];
    if (invite == null) throw const AppException(AppErrorCode.inviteInvalid);
    final String key = '${invite.groupId}_${_me()}';
    if (_requests[key]?.status == JoinRequestStatus.pending) {
      _requests.remove(key);
      _changes.add(null);
    }
  }

  @override
  Stream<List<JoinRequest>> watchPendingRequests(String groupId) async* {
    List<JoinRequest> now() => _requests.values
        .where((JoinRequest r) => r.groupId == groupId && r.status == JoinRequestStatus.pending)
        .toList()
      ..sort((JoinRequest a, JoinRequest b) => a.createdAt.compareTo(b.createdAt));
    yield now();
    yield* _changes.stream.map((_) => now());
  }

  @override
  Future<void> decide(String groupId, String requesterUid, {required bool approve}) async {
    final String me = _me();
    final Group g = _group(groupId);
    _assertCanManage(g, me);
    final String key = '${groupId}_$requesterUid';
    final JoinRequest? r = _requests[key];
    if (r == null || r.status != JoinRequestStatus.pending) {
      throw const AppException(AppErrorCode.notFound);
    }
    JoinRequest withStatus(JoinRequestStatus s) => JoinRequest(
      groupId: r.groupId,
      uid: r.uid,
      firstName: r.firstName,
      lastName: r.lastName,
      photoUrl: r.photoUrl,
      status: s,
      createdAt: r.createdAt,
    );
    if (!approve) {
      _requests[key] = withStatus(JoinRequestStatus.rejected);
      _changes.add(null);
      return;
    }
    if (!g.hasMember(requesterUid)) {
      if (g.memberIds.length >= _capacityOf(groupId)) {
        throw const AppException(AppErrorCode.groupFull);
      }
      groups.seedMember(
        GroupMember(
          uid: requesterUid,
          groupId: groupId,
          firstName: r.firstName,
          lastName: r.lastName,
          photoUrl: r.photoUrl,
          // Quem entra por link não compartilha nada até escolher.
          sharingLocation: false,
          joinedAt: _clock(),
        ),
      );
    }
    _requests[key] = withStatus(JoinRequestStatus.approved);
    _changes.add(null);
  }
}
