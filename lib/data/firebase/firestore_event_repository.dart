import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/group_event.dart';
import '../repositories/event_repository.dart';
import 'firebase_error_mapper.dart';
import 'firestore_paths.dart';

class FirestoreEventRepository implements EventRepository {
  FirestoreEventRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  Stream<List<GroupEvent>> watchEvents(String groupId, DateTime since) => _db
      .collection(FirestorePaths.events(groupId))
      .where('createdAt', isGreaterThanOrEqualTo: since.millisecondsSinceEpoch)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map(
        (QuerySnapshot<Map<String, dynamic>> q) => q.docs
            .map(
              (QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                  GroupEvent.fromMap(d.data()),
            )
            .toList(),
      );

  @override
  String newEventId(String groupId) =>
      _db.collection(FirestorePaths.events(groupId)).doc().id;

  @override
  Future<void> addEvent(GroupEvent event) async {
    try {
      await _db
          .collection(FirestorePaths.events(event.groupId))
          .doc(event.id)
          .set(event.toMap());
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }
}
