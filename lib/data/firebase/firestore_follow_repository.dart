import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/follow/trip_follow.dart';
import '../repositories/follow_repository.dart';
import 'firebase_error_mapper.dart';
import 'firestore_paths.dart';

class FirestoreFollowRepository implements FollowRepository {
  FirestoreFollowRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _col(String groupId) =>
      _db.collection(FirestorePaths.tripFollows(groupId));

  Stream<List<TripFollow>> _watch(String groupId, String field, String uid) =>
      _col(groupId)
          .where(field, isEqualTo: uid)
          .snapshots()
          .map(
            (QuerySnapshot<Map<String, dynamic>> q) => <TripFollow>[
              for (final QueryDocumentSnapshot<Map<String, dynamic>> d in q.docs)
                TripFollow.fromMap(groupId, d.data()),
            ],
          )
          .handleError((Object _) {});

  @override
  Stream<List<TripFollow>> watchAsFollower(String groupId, String uid) =>
      _watch(groupId, 'followerUid', uid);

  @override
  Stream<List<TripFollow>> watchAsTarget(String groupId, String uid) =>
      _watch(groupId, 'targetUid', uid);

  @override
  Future<void> request(
    String groupId,
    String followerUid,
    String targetUid,
  ) async {
    try {
      await _col(groupId).doc('${followerUid}_$targetUid').set(<String, dynamic>{
        'followerUid': followerUid,
        'targetUid': targetUid,
        'status': 'pending',
        'createdAt': DateTime.now().millisecondsSinceEpoch,
      });
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> approve(TripFollow follow, DateTime expiresAt) async {
    try {
      await _col(follow.groupId).doc(follow.id).update(<String, dynamic>{
        'status': 'approved',
        'expiresAt': expiresAt.millisecondsSinceEpoch,
      });
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> end(TripFollow follow) async {
    try {
      await _col(follow.groupId).doc(follow.id).delete();
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }
}
