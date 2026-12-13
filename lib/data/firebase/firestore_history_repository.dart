import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/location_point.dart';
import '../repositories/history_repository.dart';
import 'firebase_error_mapper.dart';
import 'firestore_paths.dart';

class FirestoreHistoryRepository implements HistoryRepository {
  FirestoreHistoryRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  Future<void> appendPoints(
    String circleId,
    String uid,
    List<LocationPoint> points,
  ) async {
    if (points.isEmpty) return;
    try {
      final WriteBatch batch = _db.batch();
      final CollectionReference<Map<String, dynamic>> col = _db.collection(
        FirestorePaths.history(circleId, uid),
      );
      for (final LocationPoint p in points) {
        batch.set(col.doc(p.id), p.toMap());
      }
      await batch.commit();
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<List<LocationPoint>> fetchPoints(
    String circleId,
    String uid,
    DateTime from,
    DateTime to,
  ) async {
    try {
      final QuerySnapshot<Map<String, dynamic>> q = await _db
          .collection(FirestorePaths.history(circleId, uid))
          .where(
            'timestamp',
            isGreaterThanOrEqualTo: from.millisecondsSinceEpoch,
          )
          .where('timestamp', isLessThan: to.millisecondsSinceEpoch)
          .orderBy('timestamp')
          .get();
      return q.docs
          .map(
            (QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                LocationPoint.fromMap(d.data()),
          )
          .toList();
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }
}
