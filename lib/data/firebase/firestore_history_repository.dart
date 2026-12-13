import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/drive.dart';
import '../models/location_point.dart';
import '../repositories/history_repository.dart';
import 'firebase_error_mapper.dart';
import 'firestore_paths.dart';

class FirestoreHistoryRepository implements HistoryRepository {
  FirestoreHistoryRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  Future<void> appendPoints(String circleId, String uid, List<LocationPoint> points) async {
    if (points.isEmpty) return;
    try {
      final WriteBatch batch = _db.batch();
      final CollectionReference<Map<String, dynamic>> col =
          _db.collection(FirestorePaths.history(circleId, uid));
      for (final LocationPoint p in points) {
        batch.set(col.doc(p.id), p.toMap());
      }
      await batch.commit();
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<List<LocationPoint>> fetchPoints(String circleId, String uid, DateTime from, DateTime to) async {
    try {
      final QuerySnapshot<Map<String, dynamic>> q = await _db
          .collection(FirestorePaths.history(circleId, uid))
          .where('timestamp', isGreaterThanOrEqualTo: from.millisecondsSinceEpoch)
          .where('timestamp', isLessThan: to.millisecondsSinceEpoch)
          .orderBy('timestamp')
          .get();
      return q.docs
          .map((QueryDocumentSnapshot<Map<String, dynamic>> d) => LocationPoint.fromMap(d.data()))
          .toList();
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> saveDrive(String circleId, Drive drive) async {
    try {
      await _db.collection(FirestorePaths.drives(circleId, drive.uid)).doc(drive.id).set(drive.toMap());
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Stream<List<Drive>> watchDrives(String circleId, String uid, DateTime since) => _db
      .collection(FirestorePaths.drives(circleId, uid))
      .where('startedAt', isGreaterThanOrEqualTo: since.millisecondsSinceEpoch)
      .orderBy('startedAt', descending: true)
      .snapshots()
      .map((QuerySnapshot<Map<String, dynamic>> q) =>
          q.docs.map((QueryDocumentSnapshot<Map<String, dynamic>> d) => Drive.fromMap(d.data())).toList());
}
