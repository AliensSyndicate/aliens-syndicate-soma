import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../core/errors/app_exception.dart';
import '../models/app_user.dart';
import '../models/circle.dart';
import '../models/circle_member.dart';
import '../models/connection_profile.dart';
import '../models/member_location.dart';
import '../repositories/circle_repository.dart';
import 'firebase_error_mapper.dart';
import 'firestore_paths.dart';

class FirestoreCircleRepository implements CircleRepository {
  FirestoreCircleRepository({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  }) : _db = firestore ?? FirebaseFirestore.instance,
       _storage = storage ?? FirebaseStorage.instance;

  final FirebaseFirestore _db;
  final FirebaseStorage _storage;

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
  }) async {
    try {
      final DocumentReference<Map<String, dynamic>> ref = _db
          .collection(FirestorePaths.circles)
          .doc();
      final DateTime now = DateTime.now();
      final Circle circle = Circle(
        id: ref.id,
        name: name.trim(),
        ownerId: owner.uid,
        memberIds: <String>[owner.uid],
        createdAt: now,
      );
      final WriteBatch batch = _db.batch()
        ..set(ref, circle.toMap())
        ..set(
          _db.doc(FirestorePaths.member(circle.id, owner.uid)),
          _memberFor(circle.id, owner).toMap(),
        );
      await batch.commit();
      return circle;
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> addMember(
    String circleId, {
    required AppUser adder,
    required ConnectionProfile person,
  }) async {
    try {
      final DocumentReference<Map<String, dynamic>> circleRef = _db.doc(
        FirestorePaths.circle(circleId),
      );
      final Circle circle = Circle.fromMap((await circleRef.get()).data()!);
      if (circle.hasMember(person.uid)) {
        throw const AppException(AppErrorCode.alreadyMember);
      }
      if (circle.isFull) throw const AppException(AppErrorCode.groupFull);
      // The security rules refuse anyone who is not a connection of the adder.
      final WriteBatch batch = _db.batch()
        ..update(circleRef, <String, Object>{
          'memberIds': FieldValue.arrayUnion(<String>[person.uid]),
        })
        ..set(
          _db.doc(FirestorePaths.member(circleId, person.uid)),
          CircleMember(
            uid: person.uid,
            circleId: circleId,
            firstName: person.firstName,
            lastName: person.lastName,
            photoUrl: person.photoUrl,
            // Added by someone else: nothing is shared until they choose to.
            sharingLocation: false,
            joinedAt: DateTime.now(),
          ).toMap(),
        );
      await batch.commit();
    } on AppException {
      rethrow;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw const AppException(AppErrorCode.notConnected);
      }
      throw FirebaseErrorMapper.map(e);
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> updateGroup(
    String circleId, {
    String? name,
    String? description,
  }) => _guard(
    () => _applyGroupChange(circleId, <String, Object?>{
      'name': ?name?.trim(),
      'description': ?description?.trim(),
    }),
  );

  @override
  Future<String> uploadGroupPhoto(String circleId, Uint8List bytes) async {
    try {
      final Reference ref = _storage.ref(FirestorePaths.groupPhoto(circleId));
      await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
      final String url = await ref.getDownloadURL();
      await _applyGroupChange(circleId, <String, Object?>{'photoUrl': url});
      return url;
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  Future<void> _applyGroupChange(
    String circleId,
    Map<String, Object?> changes,
  ) async {
    if (changes.isEmpty) return;
    await _db
        .doc(FirestorePaths.circle(circleId))
        .update(changes.map((String k, Object? v) => MapEntry(k, v!)));
  }

  @override
  Future<void> leaveCircle(String circleId, String uid) async {
    try {
      final DocumentReference<Map<String, dynamic>> ref = _db.doc(
        FirestorePaths.circle(circleId),
      );
      final Circle circle = Circle.fromMap((await ref.get()).data()!);
      if (circle.memberIds.every((String id) => id == uid)) {
        await _deleteGroup(circle, uid);
        return;
      }
      await (_db.batch()
            ..delete(_db.doc(FirestorePaths.member(circleId, uid)))
            ..update(ref, <String, Object>{
              'memberIds': FieldValue.arrayRemove(<String>[uid]),
            }))
          .commit();
    } on AppException {
      rethrow;
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> removeMember(String circleId, String uid) => _guard(() async {
    final DocumentReference<Map<String, dynamic>> ref = _db.doc(
      FirestorePaths.circle(circleId),
    );
    await (_db.batch()
          ..update(ref, <String, Object>{
            'memberIds': FieldValue.arrayRemove(<String>[uid]),
          })
          ..delete(_db.doc(FirestorePaths.member(circleId, uid))))
        .commit();
  });

  /// Documents deleted per batch (Firestore allows 500 writes in one).
  static const int _batchSize = 400;

  /// Deletes the group once its last member leaves: everything inside it
  /// first (places, alerts, check-ins with their comments, Rastros, and each
  /// member's history), in batches, then the group itself together with the
  /// last member's own document. The security rules allow this only to the
  /// sole remaining member. If it stops halfway the person is still a member
  /// and can leave again.
  Future<void> _deleteGroup(Circle circle, String lastUid) async {
    final String id = circle.id;
    final List<DocumentReference<Map<String, dynamic>>> inside =
        <DocumentReference<Map<String, dynamic>>>[];

    Future<void> collect(String path) async {
      final QuerySnapshot<Map<String, dynamic>> q = await _db
          .collection(path)
          .get();
      inside.addAll(
        q.docs.map(
          (QueryDocumentSnapshot<Map<String, dynamic>> d) => d.reference,
        ),
      );
    }

    await collect(FirestorePaths.places(id));
    await collect(FirestorePaths.placeAlerts(id));
    await collect(FirestorePaths.rastros(id));
    final QuerySnapshot<Map<String, dynamic>> events = await _db
        .collection(FirestorePaths.events(id))
        .get();
    for (final QueryDocumentSnapshot<Map<String, dynamic>> e in events.docs) {
      await collect(FirestorePaths.comments(id, e.id));
      inside.add(e.reference);
    }
    final QuerySnapshot<Map<String, dynamic>> people = await _db
        .collection(FirestorePaths.members(id))
        .get();
    for (final QueryDocumentSnapshot<Map<String, dynamic>> m in people.docs) {
      await collect(FirestorePaths.history(id, m.id));
      if (m.id != lastUid) inside.add(m.reference);
    }

    for (int i = 0; i < inside.length; i += _batchSize) {
      final WriteBatch batch = _db.batch();
      for (final DocumentReference<Map<String, dynamic>> r
          in inside.skip(i).take(_batchSize)) {
        batch.delete(r);
      }
      await batch.commit();
    }
    await (_db.batch()
          ..delete(_db.doc(FirestorePaths.member(id, lastUid)))
          ..delete(_db.doc(FirestorePaths.circle(id))))
        .commit();

    // The picture is not essential: leave it if the delete is refused.
    try {
      await _storage.ref(FirestorePaths.groupPhoto(id)).delete();
    } on Object {
      // No picture, or not allowed: nothing to do.
    }
  }

  // ---- Own sharing, profile and location ---------------------------------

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
      if (stored != null && stored.timestamp.isAfter(location.timestamp)) {
        return;
      }
      tx.update(ref, <String, Object>{'location': location.toMap()});
    }),
  );

  @override
  Future<void> setLiveWatch(String circleId, String uid, {DateTime? until}) =>
      _guard(
        () => _db.doc(FirestorePaths.member(circleId, uid)).update(
          <String, Object?>{'liveWatchUntil': until?.millisecondsSinceEpoch},
        ),
      );

  CircleMember _memberFor(String circleId, AppUser user) =>
      CircleMember(
        uid: user.uid,
        circleId: circleId,
        firstName: user.firstName,
        lastName: user.lastName,
        photoUrl: user.photoUrl,
        joinedAt: DateTime.now(),
      );

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }
}
