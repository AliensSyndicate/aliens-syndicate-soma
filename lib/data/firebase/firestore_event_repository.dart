import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/circle_event.dart';
import '../models/event_comment.dart';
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

  @override
  Stream<List<EventComment>> watchComments(String circleId, String eventId) =>
      _db
          .collection(FirestorePaths.comments(circleId, eventId))
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map(
            (QuerySnapshot<Map<String, dynamic>> q) => q.docs
                .map(
                  (QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                      EventComment.fromMap(d.data()),
                )
                .toList(),
          );

  @override
  String newCommentId(String circleId, String eventId) =>
      _db.collection(FirestorePaths.comments(circleId, eventId)).doc().id;

  @override
  Future<void> addComment(EventComment comment) async {
    try {
      // Um Rastro publicado sem check-in não tem documento de evento para contar
      // comentários: o comentário ainda é salvo, apenas o contador é ignorado.
      final bool eventExists =
          (await _db
                  .collection(FirestorePaths.events(comment.circleId))
                  .doc(comment.eventId)
                  .get())
              .exists;
      final WriteBatch batch = _db.batch();
      final DocumentReference<Map<String, dynamic>> commentRef = _db
          .collection(
            FirestorePaths.comments(comment.circleId, comment.eventId),
          )
          .doc(comment.id);
      final DocumentReference<Map<String, dynamic>> eventRef = _db
          .collection(FirestorePaths.events(comment.circleId))
          .doc(comment.eventId);
      batch.set(commentRef, comment.toMap());
      if (eventExists) {
        batch.update(eventRef, <String, dynamic>{
          'commentCount': FieldValue.increment(1),
        });
      }
      await batch.commit();
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }
}
