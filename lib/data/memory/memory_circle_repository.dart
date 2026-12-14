import 'dart:typed_data';

import '../../core/errors/app_exception.dart';
import '../models/app_user.dart';
import '../models/circle.dart';
import '../models/circle_member.dart';
import '../models/connection_profile.dart';
import '../models/member_location.dart';
import '../repositories/circle_repository.dart';
import 'memory_connection_repository.dart';
import 'memory_store.dart';

class MemoryCircleRepository implements CircleRepository {
  MemoryCircleRepository({MemoryConnectionRepository? connections})
    : connections = connections ?? MemoryConnectionRepository();

  /// Who is connected with whom; adding a member checks it.
  final MemoryConnectionRepository connections;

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
  }) async {
    final DateTime now = DateTime.now();
    final Circle circle = Circle(
      id: circles.newId('circle'),
      name: name.trim(),
      ownerId: owner.uid,
      memberIds: <String>[owner.uid],
      createdAt: now,
    );
    circles.put(circle.id, circle);
    _addMember(circle.id, owner);
    return circle;
  }

  @override
  Future<void> addMember(
    String circleId, {
    required AppUser adder,
    required ConnectionProfile person,
  }) async {
    final Circle? circle = circles[circleId];
    if (circle == null || !circle.hasMember(adder.uid)) {
      throw const AppException(AppErrorCode.permissionDenied);
    }
    if (circle.hasMember(person.uid)) {
      throw const AppException(AppErrorCode.alreadyMember);
    }
    if (circle.isFull) throw const AppException(AppErrorCode.groupFull);
    if (!connections.areConnected(adder.uid, person.uid)) {
      throw const AppException(AppErrorCode.notConnected);
    }
    circles.put(
      circleId,
      circle.copyWith(memberIds: <String>[...circle.memberIds, person.uid]),
    );
    members.put(
      _memberKey(circleId, person.uid),
      CircleMember(
        uid: person.uid,
        circleId: circleId,
        firstName: person.firstName,
        lastName: person.lastName,
        photoUrl: person.photoUrl,
        // Added by someone else: nothing is shared until they choose to.
        sharingLocation: false,
        joinedAt: DateTime.now(),
      ),
    );
  }

  void _addMember(String circleId, AppUser user) {
    members.put(
      _memberKey(circleId, user.uid),
      CircleMember(
        uid: user.uid,
        circleId: circleId,
        firstName: user.firstName,
        lastName: user.lastName,
        photoUrl: user.photoUrl,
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
  Future<void> updateGroup(
    String circleId, {
    String? name,
    String? description,
  }) async {
    final Circle? c = circles[circleId];
    if (c == null) return;
    circles.put(
      circleId,
      c.copyWith(
        name: name?.trim(),
        description: description?.trim(),
      ),
    );
  }

  @override
  Future<String> uploadGroupPhoto(String circleId, Uint8List bytes) async {
    final String url = 'memory://group/$circleId/${bytes.length}';
    final Circle? c = circles[circleId];
    if (c != null) circles.put(circleId, c.copyWith(photoUrl: url));
    return url;
  }

  @override
  Future<void> leaveCircle(String circleId, String uid) async {
    final Circle? c = circles[circleId];
    if (c == null) return;
    _dropMember(c, uid);
  }

  @override
  Future<void> removeMember(String circleId, String uid) async {
    final Circle? c = circles[circleId];
    if (c == null || !c.hasMember(uid)) {
      throw const AppException(AppErrorCode.notFound);
    }
    _dropMember(c, uid);
  }

  /// Removes [uid] from [c]; the last member leaving deletes the group.
  void _dropMember(Circle c, String uid) {
    final List<String> remaining = c.memberIds
        .where((String id) => id != uid)
        .toList();
    members.remove(_memberKey(c.id, uid));
    if (remaining.isEmpty) {
      circles.remove(c.id);
    } else {
      circles.put(c.id, c.copyWith(memberIds: remaining));
    }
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
