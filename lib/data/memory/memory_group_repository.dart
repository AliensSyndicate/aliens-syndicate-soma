import 'dart:async';
import 'dart:typed_data';

import '../../core/errors/app_exception.dart';
import '../models/app_user.dart';
import '../models/group.dart';
import '../models/group_member.dart';
import '../models/connection_profile.dart';
import '../models/member_location.dart';
import '../repositories/group_repository.dart';
import '../../domain/privacy/sharing_level.dart';
import 'memory_connection_repository.dart';
import 'memory_privacy_repository.dart';
import 'memory_store.dart';

class MemoryGroupRepository implements GroupRepository {
  MemoryGroupRepository({
    MemoryConnectionRepository? connections,
    MemoryPrivacyRepository? privacy,
  }) : connections = connections ?? MemoryConnectionRepository(),
       privacy = privacy ?? MemoryPrivacyRepository();

  final MemoryConnectionRepository connections;
  final MemoryPrivacyRepository privacy;

  final MemoryCollection<Group> groups = MemoryCollection<Group>();
  final MemoryCollection<GroupMember> members = MemoryCollection<GroupMember>();

  String _memberKey(String groupId, String uid) => '$groupId/$uid';

  @override
  Stream<List<Group>> watchGroups(String uid) => groups.watch(
    (Iterable<Group> all) =>
        all.where((Group c) => c.hasMember(uid)).toList()
          ..sort((Group a, Group b) => a.createdAt.compareTo(b.createdAt)),
  );

  @override
  Stream<List<GroupMember>> watchMembers(
    String groupId, {
    String? viewerUid,
  }) {
    List<GroupMember> project() => <GroupMember>[
      for (final GroupMember m in members.values)
        if (m.groupId == groupId) _seenBy(m, viewerUid),
    ];
    late final StreamController<List<GroupMember>> out;
    StreamSubscription<void>? a;
    StreamSubscription<void>? b;
    out = StreamController<List<GroupMember>>(
      onListen: () {
        out.add(project());
        void push(void _) => out.add(project());
        a = members.changes.listen(push);
        b = privacy.changes.listen(push);
      },
      onCancel: () async {
        await a?.cancel();
        await b?.cancel();
      },
    );
    return out.stream;
  }

  /// Aplica o nível que o dono permitiu a [viewerUid]: sem regra para si
  /// mesmo, [SharingLevel.none] remove a posição e aproximada a embaralha.
  GroupMember _seenBy(GroupMember m, String? viewerUid) {
    if (viewerUid == null || viewerUid == m.uid) return m;
    switch (privacy.current(m.uid).levelFor(viewerUid)) {
      case SharingLevel.exact:
        return m;
      case SharingLevel.none:
        return m.copyWith(sharingLocation: false, clearLocation: true);
      case SharingLevel.approximate:
        final MemberLocation? l = m.location;
        return l == null
            ? m
            : m.copyWith(location: LocationObfuscator.approximate(l));
    }
  }

  @override
  Future<Group> createGroup({
    required String name,
    required AppUser owner,
  }) async {
    final DateTime now = DateTime.now();
    final Group group = Group(
      id: groups.newId('group'),
      name: name.trim(),
      ownerId: owner.uid,
      memberIds: <String>[owner.uid],
      createdAt: now,
    );
    groups.put(group.id, group);
    _addMember(group.id, owner);
    return group;
  }

  /// Liga a assinatura Plus: capacidade do grupo e titular (só ele adiciona).
  int Function(String groupId)? capacityOf;
  String? Function(String groupId)? payerOf;

  @override
  Future<void> addMember(
    String groupId, {
    required AppUser adder,
    required ConnectionProfile person,
  }) async {
    final Group? group = groups[groupId];
    if (group == null || !group.hasMember(adder.uid)) {
      throw const AppException(AppErrorCode.permissionDenied);
    }
    if (group.hasMember(person.uid)) {
      throw const AppException(AppErrorCode.alreadyMember);
    }
    final String? payer = payerOf?.call(groupId);
    if (payer != null && payer != adder.uid) {
      throw const AppException(AppErrorCode.notGroupAdmin);
    }
    if (group.memberIds.length >= (capacityOf?.call(groupId) ?? Group.maxMembers)) {
      throw const AppException(AppErrorCode.groupFull);
    }
    if (!connections.areConnected(adder.uid, person.uid)) {
      throw const AppException(AppErrorCode.notConnected);
    }
    groups.put(
      groupId,
      group.copyWith(memberIds: <String>[...group.memberIds, person.uid]),
    );
    members.put(
      _memberKey(groupId, person.uid),
      GroupMember(
        uid: person.uid,
        groupId: groupId,
        firstName: person.firstName,
        lastName: person.lastName,
        photoUrl: person.photoUrl,
        // Adicionado por outra pessoa: nada é compartilhado até ela optar por isso.
        sharingLocation: false,
        joinedAt: DateTime.now(),
      ),
    );
  }

  void _addMember(String groupId, AppUser user) {
    members.put(
      _memberKey(groupId, user.uid),
      GroupMember(
        uid: user.uid,
        groupId: groupId,
        firstName: user.firstName,
        lastName: user.lastName,
        photoUrl: user.photoUrl,
        joinedAt: DateTime.now(),
      ),
    );
  }

  void seedMember(GroupMember member) {
    members.put(_memberKey(member.groupId, member.uid), member);
    final Group? group = groups[member.groupId];
    if (group != null && !group.hasMember(member.uid)) {
      groups.put(
        group.id,
        group.copyWith(memberIds: <String>[...group.memberIds, member.uid]),
      );
    }
  }

  @override
  Future<void> updateGroup(
    String groupId, {
    String? name,
    String? description,
  }) async {
    final Group? c = groups[groupId];
    if (c == null) return;
    groups.put(
      groupId,
      c.copyWith(name: name?.trim(), description: description?.trim()),
    );
  }

  @override
  Future<String> uploadGroupPhoto(String groupId, Uint8List bytes) async {
    final String url = 'memory://group/$groupId/${bytes.length}';
    final Group? c = groups[groupId];
    if (c != null) groups.put(groupId, c.copyWith(photoUrl: url));
    return url;
  }

  @override
  Future<void> leaveGroup(String groupId, String uid) async {
    final Group? c = groups[groupId];
    if (c == null) return;
    _dropMember(c, uid);
  }

  @override
  Future<void> removeMember(String groupId, String uid) async {
    final Group? c = groups[groupId];
    if (c == null || !c.hasMember(uid)) {
      throw const AppException(AppErrorCode.notFound);
    }
    _dropMember(c, uid);
  }

  void _dropMember(Group c, String uid) {
    final List<String> remaining = c.memberIds
        .where((String id) => id != uid)
        .toList();
    members.remove(_memberKey(c.id, uid));
    if (remaining.isEmpty) {
      groups.remove(c.id);
    } else {
      groups.put(c.id, c.copyWith(memberIds: remaining));
    }
  }

  @override
  Future<void> setLocationSharing(
    String groupId,
    String uid, {
    required bool enabled,
  }) async {
    final GroupMember? m = members[_memberKey(groupId, uid)];
    if (m == null) return;
    members.put(
      _memberKey(groupId, uid),
      GroupMember(
        uid: m.uid,
        groupId: m.groupId,
        firstName: m.firstName,
        lastName: m.lastName,
        photoUrl: m.photoUrl,
        sharingLocation: enabled,
        location: enabled ? m.location : null,
        joinedAt: m.joinedAt,
      ),
    );
  }

  @override
  Future<void> updateMemberProfile(String groupId, AppUser user) async {
    final GroupMember? m = members[_memberKey(groupId, user.uid)];
    if (m == null) return;
    members.put(
      _memberKey(groupId, user.uid),
      m.copyWith(
        firstName: user.firstName,
        lastName: user.lastName,
        photoUrl: user.photoUrl,
      ),
    );
  }

  @override
  Future<void> publishLocation(
    String groupId,
    String uid,
    MemberLocation location,
  ) async {
    final GroupMember? m = members[_memberKey(groupId, uid)];
    if (m == null || !m.sharingLocation) return;
    final MemberLocation? stored = m.location;
    if (stored != null && stored.timestamp.isAfter(location.timestamp)) return;
    members.put(_memberKey(groupId, uid), m.copyWith(location: location));
  }

  @override
  Future<void> setLiveWatch(
    String groupId,
    String uid, {
    DateTime? until,
  }) async {
    final GroupMember? m = members[_memberKey(groupId, uid)];
    if (m == null) return;
    members.put(
      _memberKey(groupId, uid),
      m.copyWith(liveWatchUntil: until, clearLiveWatch: until == null),
    );
  }
}
