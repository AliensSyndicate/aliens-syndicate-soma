import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/errors/app_exception.dart';
import '../../domain/circles/invite_code.dart';
import '../models/app_user.dart';
import '../models/circle.dart';
import '../models/circle_member.dart';
import '../models/member_location.dart';
import '../models/member_role.dart';
import '../repositories/circle_repository.dart';
import 'firebase_error_mapper.dart';
import 'firestore_paths.dart';

class FirestoreCircleRepository implements CircleRepository {
  FirestoreCircleRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  Stream<List<Circle>> watchCircles(String uid) => _db
      .collection(FirestorePaths.circles)
      .where('memberIds', arrayContains: uid)
      .snapshots()
      .map(
        (QuerySnapshot<Map<String, dynamic>> q) =>
            q.docs
                .map(
                  (QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                      Circle.fromMap(d.data()),
                )
                .toList()
              ..sort(
                (Circle a, Circle b) => a.createdAt.compareTo(b.createdAt),
              ),
      );

  @override
  Stream<List<CircleMember>> watchMembers(String circleId) => _db
      .collection(FirestorePaths.members(circleId))
      .snapshots()
      .map(
        (QuerySnapshot<Map<String, dynamic>> q) => q.docs
            .map(
              (QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                  CircleMember.fromMap(d.data()),
            )
            .toList(),
      );

  @override
  Future<Circle> createCircle({
    required String name,
    required AppUser owner,
    required MemberRole role,
  }) async {
    try {
      final DocumentReference<Map<String, dynamic>> ref = _db
          .collection(FirestorePaths.circles)
          .doc();
      final DateTime now = DateTime.now();
      final String code = await _freeCode();
      final Circle circle = Circle(
        id: ref.id,
        name: name.trim(),
        ownerId: owner.uid,
        memberIds: <String>[owner.uid],
        adminIds: <String>[owner.uid],
        inviteCode: code,
        inviteCodeExpiresAt: now.add(InviteCode.validity),
        createdAt: now,
      );
      final WriteBatch batch = _db.batch()
        ..set(ref, circle.toMap())
        ..set(_db.doc(FirestorePaths.inviteCode(code)), _codeDoc(circle))
        ..set(
          _db.doc(FirestorePaths.member(circle.id, owner.uid)),
          _memberFor(circle.id, owner, role, isAdmin: true).toMap(),
        );
      await batch.commit();
      return circle;
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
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
    try {
      final DocumentSnapshot<Map<String, dynamic>> codeDoc = await _db
          .doc(FirestorePaths.inviteCode(normalized))
          .get();
      if (!codeDoc.exists)
        throw const AppException(AppErrorCode.invalidInviteCode);
      final Map<String, dynamic> data = codeDoc.data()!;
      final DateTime expires = DateTime.fromMillisecondsSinceEpoch(
        (data['expiresAt'] as num).toInt(),
      );
      if (expires.isBefore(DateTime.now()))
        throw const AppException(AppErrorCode.expiredInviteCode);
      final String circleId = data['circleId'] as String;
      final List<String> memberIds =
          (data['memberIds'] as List<dynamic>? ?? <dynamic>[]).cast<String>();
      if (memberIds.contains(user.uid))
        throw const AppException(AppErrorCode.alreadyMember);

      final DocumentReference<Map<String, dynamic>> circleRef = _db.doc(
        FirestorePaths.circle(circleId),
      );
      final WriteBatch batch = _db.batch()
        ..update(circleRef, <String, Object>{
          'memberIds': FieldValue.arrayUnion(<String>[user.uid]),
          'lastJoinCode': normalized,
        })
        ..update(
          _db.doc(FirestorePaths.inviteCode(normalized)),
          <String, Object>{
            'memberIds': FieldValue.arrayUnion(<String>[user.uid]),
          },
        )
        ..set(
          _db.doc(FirestorePaths.member(circleId, user.uid)),
          _memberFor(circleId, user, role, isAdmin: false).toMap(),
        );
      await batch.commit();
      final DocumentSnapshot<Map<String, dynamic>> joined = await circleRef
          .get();
      return Circle.fromMap(joined.data()!);
    } on AppException {
      rethrow;
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> renameCircle(String circleId, String name) => _guard(
    () => _db.doc(FirestorePaths.circle(circleId)).update(<String, Object>{
      'name': name.trim(),
    }),
  );

  @override
  Future<Circle> regenerateInviteCode(String circleId) async {
    try {
      final DocumentReference<Map<String, dynamic>> ref = _db.doc(
        FirestorePaths.circle(circleId),
      );
      final Circle current = Circle.fromMap((await ref.get()).data()!);
      final String code = await _freeCode();
      final Circle updated = current.copyWith(
        inviteCode: code,
        inviteCodeExpiresAt: DateTime.now().add(InviteCode.validity),
      );
      final WriteBatch batch = _db.batch()
        ..update(ref, <String, Object>{
          'inviteCode': updated.inviteCode,
          'inviteCodeExpiresAt':
              updated.inviteCodeExpiresAt.millisecondsSinceEpoch,
        })
        ..delete(_db.doc(FirestorePaths.inviteCode(current.inviteCode)))
        ..set(_db.doc(FirestorePaths.inviteCode(code)), _codeDoc(updated));
      await batch.commit();
      return updated;
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> leaveCircle(String circleId, String uid) async {
    try {
      final DocumentReference<Map<String, dynamic>> ref = _db.doc(
        FirestorePaths.circle(circleId),
      );
      final Circle circle = Circle.fromMap((await ref.get()).data()!);
      final List<String> remaining = circle.memberIds
          .where((String id) => id != uid)
          .toList();
      final List<String> admins = circle.adminIds
          .where((String id) => id != uid)
          .toList();
      if (remaining.isNotEmpty && admins.isEmpty) {
        throw const AppException(AppErrorCode.lastAdmin);
      }
      final WriteBatch batch = _db.batch()
        ..delete(_db.doc(FirestorePaths.member(circleId, uid)));
      if (remaining.isEmpty) {
        batch
          ..delete(ref)
          ..delete(_db.doc(FirestorePaths.inviteCode(circle.inviteCode)));
      } else {
        batch
          ..update(ref, <String, Object>{
            'memberIds': FieldValue.arrayRemove(<String>[uid]),
            'adminIds': FieldValue.arrayRemove(<String>[uid]),
          })
          ..update(
            _db.doc(FirestorePaths.inviteCode(circle.inviteCode)),
            <String, Object>{
              'memberIds': FieldValue.arrayRemove(<String>[uid]),
            },
          );
      }
      await batch.commit();
    } on AppException {
      rethrow;
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> removeMember(String circleId, String uid) async {
    try {
      final DocumentReference<Map<String, dynamic>> ref = _db.doc(
        FirestorePaths.circle(circleId),
      );
      final Circle circle = Circle.fromMap((await ref.get()).data()!);
      final WriteBatch batch = _db.batch()
        ..update(ref, <String, Object>{
          'memberIds': FieldValue.arrayRemove(<String>[uid]),
          'adminIds': FieldValue.arrayRemove(<String>[uid]),
        })
        ..update(
          _db.doc(FirestorePaths.inviteCode(circle.inviteCode)),
          <String, Object>{
            'memberIds': FieldValue.arrayRemove(<String>[uid]),
          },
        )
        ..delete(_db.doc(FirestorePaths.member(circleId, uid)));
      await batch.commit();
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> setAdmin(String circleId, String uid, {required bool isAdmin}) =>
      _guard(() {
        final WriteBatch batch = _db.batch()
          ..update(_db.doc(FirestorePaths.circle(circleId)), <String, Object>{
            'adminIds': isAdmin
                ? FieldValue.arrayUnion(<String>[uid])
                : FieldValue.arrayRemove(<String>[uid]),
          })
          ..update(
            _db.doc(FirestorePaths.member(circleId, uid)),
            <String, Object>{'isAdmin': isAdmin},
          );
        return batch.commit();
      });

  @override
  Future<void> setLocationSharing(
    String circleId,
    String uid, {
    required bool enabled,
  }) => _guard(
    () =>
        _db.doc(FirestorePaths.member(circleId, uid)).update(<String, Object?>{
          'sharingLocation': enabled,
          if (!enabled) 'location': null,
        }),
  );

  @override
  Future<void> updateMemberProfile(String circleId, AppUser user) => _guard(
    () => _db.doc(FirestorePaths.member(circleId, user.uid)).update(
      <String, Object?>{
        'firstName': user.firstName,
        'lastName': user.lastName,
        'photoUrl': user.photoUrl,
      },
    ),
  );

  @override
  Future<void> publishLocation(
    String circleId,
    String uid,
    MemberLocation location,
  ) => _guard(
    () => _db.runTransaction((Transaction tx) async {
      final DocumentReference<Map<String, dynamic>> ref = _db.doc(
        FirestorePaths.member(circleId, uid),
      );
      final DocumentSnapshot<Map<String, dynamic>> snap = await tx.get(ref);
      if (!snap.exists) return;
      final CircleMember member = CircleMember.fromMap(snap.data()!);
      if (!member.sharingLocation) return;
      final MemberLocation? stored = member.location;
      if (stored != null && stored.timestamp.isAfter(location.timestamp))
        return;
      tx.update(ref, <String, Object>{'location': location.toMap()});
    }),
  );

  @override
  Future<void> setLiveWatch(
    String circleId,
    String uid, {
    DateTime? until,
  }) => _guard(
    () => _db.doc(FirestorePaths.member(circleId, uid)).update(
      <String, Object?>{'liveWatchUntil': until?.millisecondsSinceEpoch},
    ),
  );

  CircleMember _memberFor(
    String circleId,
    AppUser user,
    MemberRole role, {
    required bool isAdmin,
  }) => CircleMember(
    uid: user.uid,
    circleId: circleId,
    firstName: user.firstName,
    lastName: user.lastName,
    photoUrl: user.photoUrl,
    role: role,
    isAdmin: isAdmin,
    joinedAt: DateTime.now(),
  );

  Map<String, dynamic> _codeDoc(Circle circle) => <String, dynamic>{
    'circleId': circle.id,
    'expiresAt': circle.inviteCodeExpiresAt.millisecondsSinceEpoch,
    'memberIds': circle.memberIds,
  };

  Future<String> _freeCode() async {
    for (int attempt = 0; attempt < 5; attempt++) {
      final String code = InviteCode.generate();
      final DocumentSnapshot<Map<String, dynamic>> existing = await _db
          .doc(FirestorePaths.inviteCode(code))
          .get();
      if (!existing.exists) return code;
    }
    throw const AppException(
      AppErrorCode.unknown,
      details: 'invite code collision',
    );
  }

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }
}
