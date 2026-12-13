import '../../core/errors/app_exception.dart';
import '../../domain/circles/invite_code.dart';
import '../models/app_user.dart';
import '../models/circle.dart';
import '../models/circle_member.dart';
import '../models/member_location.dart';
import '../models/member_role.dart';
import '../repositories/circle_repository.dart';
import 'memory_store.dart';

class MemoryCircleRepository implements CircleRepository {
  final MemoryCollection<Circle> circles = MemoryCollection<Circle>();
  final MemoryCollection<CircleMember> members =
      MemoryCollection<CircleMember>();

  String _memberKey(String circleId, String uid) => '$circleId/$uid';

  @override
  Stream<List<Circle>> watchCircles(String uid) => circles.watch(
    (Iterable<Circle> all) =>
        all.where((Circle c) => c.hasMember(uid)).toList()
          ..sort((Circle a, Circle b) => a.createdAt.compareTo(b.createdAt)),
  );

  @override
  Stream<List<CircleMember>> watchMembers(String circleId) => members.watch(
    (Iterable<CircleMember> all) =>
        all.where((CircleMember m) => m.circleId == circleId).toList(),
  );

  @override
  Future<Circle> createCircle({
    required String name,
    required AppUser owner,
    required MemberRole role,
  }) async {
    final DateTime now = DateTime.now();
    final Circle circle = Circle(
      id: circles.newId('circle'),
      name: name.trim(),
      ownerId: owner.uid,
      memberIds: <String>[owner.uid],
      adminIds: <String>[owner.uid],
      inviteCode: InviteCode.generate(),
      inviteCodeExpiresAt: now.add(InviteCode.validity),
      createdAt: now,
    );
    circles.put(circle.id, circle);
    _addMember(circle.id, owner, role, isAdmin: true);
    return circle;
  }

  @override
  Future<Circle> joinWithCode({
    required String code,
    required AppUser user,
    required MemberRole role,
  }) async {
    final String normalized = InviteCode.normalize(code);
    if (!InviteCode.isWellFormed(normalized))
      throw const AppException(AppErrorCode.invalidInviteCode);
    final Circle? circle = circles.values
        .where((Circle c) => c.inviteCode == normalized)
        .firstOrNull;
    if (circle == null)
      throw const AppException(AppErrorCode.invalidInviteCode);
    if (circle.inviteCodeExpiresAt.isBefore(DateTime.now())) {
      throw const AppException(AppErrorCode.expiredInviteCode);
    }
    if (circle.hasMember(user.uid))
      throw const AppException(AppErrorCode.alreadyMember);
    final Circle updated = circle.copyWith(
      memberIds: <String>[...circle.memberIds, user.uid],
    );
    circles.put(circle.id, updated);
    _addMember(circle.id, user, role, isAdmin: false);
    return updated;
  }

  void _addMember(
    String circleId,
    AppUser user,
    MemberRole role, {
    required bool isAdmin,
  }) {
    members.put(
      _memberKey(circleId, user.uid),
      CircleMember(
        uid: user.uid,
        circleId: circleId,
        firstName: user.firstName,
        lastName: user.lastName,
        photoUrl: user.photoUrl,
        role: role,
        isAdmin: isAdmin,
        joinedAt: DateTime.now(),
      ),
    );
  }

  /// Adds an already-built member (tests and self-test seeding).
  void seedMember(CircleMember member) {
    members.put(_memberKey(member.circleId, member.uid), member);
    final Circle? circle = circles[member.circleId];
    if (circle != null && !circle.hasMember(member.uid)) {
      circles.put(
        circle.id,
        circle.copyWith(memberIds: <String>[...circle.memberIds, member.uid]),
      );
    }
  }

  @override
  Future<void> renameCircle(String circleId, String name) async {
    final Circle? c = circles[circleId];
    if (c != null) circles.put(circleId, c.copyWith(name: name.trim()));
  }

  @override
  Future<Circle> regenerateInviteCode(String circleId) async {
    final Circle c = circles[circleId]!;
    final Circle updated = c.copyWith(
      inviteCode: InviteCode.generate(),
      inviteCodeExpiresAt: DateTime.now().add(InviteCode.validity),
    );
    circles.put(circleId, updated);
    return updated;
  }

  @override
  Future<void> leaveCircle(String circleId, String uid) async {
    final Circle c = circles[circleId]!;
    final List<String> remaining = c.memberIds
        .where((String id) => id != uid)
        .toList();
    final List<String> admins = c.adminIds
        .where((String id) => id != uid)
        .toList();
    if (remaining.isNotEmpty && admins.isEmpty)
      throw const AppException(AppErrorCode.lastAdmin);
    members.remove(_memberKey(circleId, uid));
    if (remaining.isEmpty) {
      circles.remove(circleId);
    } else {
      circles.put(circleId, c.copyWith(memberIds: remaining, adminIds: admins));
    }
  }

  @override
  Future<void> removeMember(String circleId, String uid) async {
    final Circle c = circles[circleId]!;
    members.remove(_memberKey(circleId, uid));
    circles.put(
      circleId,
      c.copyWith(
        memberIds: c.memberIds.where((String id) => id != uid).toList(),
        adminIds: c.adminIds.where((String id) => id != uid).toList(),
      ),
    );
  }

  @override
  Future<void> setAdmin(
    String circleId,
    String uid, {
    required bool isAdmin,
  }) async {
    final Circle c = circles[circleId]!;
    final List<String> admins = c.adminIds
        .where((String id) => id != uid)
        .toList();
    if (isAdmin) admins.add(uid);
    circles.put(circleId, c.copyWith(adminIds: admins));
    final CircleMember? m = members[_memberKey(circleId, uid)];
    if (m != null)
      members.put(_memberKey(circleId, uid), m.copyWith(isAdmin: isAdmin));
  }

  @override
  Future<void> setLocationSharing(
    String circleId,
    String uid, {
    required bool enabled,
  }) async {
    final CircleMember? m = members[_memberKey(circleId, uid)];
    if (m == null) return;
    members.put(
      _memberKey(circleId, uid),
      CircleMember(
        uid: m.uid,
        circleId: m.circleId,
        firstName: m.firstName,
        lastName: m.lastName,
        photoUrl: m.photoUrl,
        role: m.role,
        isAdmin: m.isAdmin,
        sharingLocation: enabled,
        location: enabled ? m.location : null,
        joinedAt: m.joinedAt,
      ),
    );
  }

  @override
  Future<void> updateMemberProfile(String circleId, AppUser user) async {
    final CircleMember? m = members[_memberKey(circleId, user.uid)];
    if (m == null) return;
    members.put(
      _memberKey(circleId, user.uid),
      m.copyWith(
        firstName: user.firstName,
        lastName: user.lastName,
        photoUrl: user.photoUrl,
      ),
    );
  }

  @override
  Future<void> publishLocation(
    String circleId,
    String uid,
    MemberLocation location,
  ) async {
    final CircleMember? m = members[_memberKey(circleId, uid)];
    if (m == null || !m.sharingLocation) return;
    final MemberLocation? stored = m.location;
    if (stored != null && stored.timestamp.isAfter(location.timestamp)) return;
    members.put(_memberKey(circleId, uid), m.copyWith(location: location));
  }

  @override
  Future<void> setLiveWatch(
    String circleId,
    String uid, {
    DateTime? until,
  }) async {
    final CircleMember? m = members[_memberKey(circleId, uid)];
    if (m == null) return;
    members.put(
      _memberKey(circleId, uid),
      m.copyWith(liveWatchUntil: until, clearLiveWatch: until == null),
    );
  }
}
