import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/circle_event.dart';
import '../repositories/event_repository.dart';
import 'firebase_error_mapper.dart';
import 'firestore_paths.dart';

class FirestoreEventRepository implements EventRepository {
  FirestoreEventRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  Stream<List<CircleEvent>> watchEvents(String circleId, DateTime since) => _db
      .collection(FirestorePaths.events(circleId))
      .where('createdAt', isGreaterThanOrEqualTo: since.millisecondsSinceEpoch)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map(
        (QuerySnapshot<Map<String, dynamic>> q) => q.docs
            .map(
              (QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                  CircleEvent.fromMap(d.data()),
            )
            .toList(),
      );

  @override
  String newEventId(String circleId) =>
      _db.collection(FirestorePaths.events(circleId)).doc().id;

  @override
  Future<void> addEvent(CircleEvent event) async {
    try {
      await _db
          .collection(FirestorePaths.events(event.circleId))
          .doc(event.id)
          .set(event.toMap());
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }
}
