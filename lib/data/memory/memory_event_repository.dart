import 'dart:typed_data';

import '../models/circle_event.dart';
import '../models/event_comment.dart';
import '../repositories/event_repository.dart';
import 'memory_store.dart';

class MemoryEventRepository implements EventRepository {
  final MemoryCollection<CircleEvent> events = MemoryCollection<CircleEvent>();
  final MemoryCollection<EventComment> comments =
      MemoryCollection<EventComment>();

  @override
  Stream<List<CircleEvent>> watchEvents(String circleId, DateTime since) =>
      events.watch(
        (Iterable<CircleEvent> all) =>
            all
                .where(
                  (CircleEvent e) =>
                      e.circleId == circleId && !e.createdAt.isBefore(since),
                )
                .toList()
              ..sort(
                (CircleEvent a, CircleEvent b) =>
                    b.createdAt.compareTo(a.createdAt),
              ),
      );

  @override
  String newEventId(String circleId) => events.newId('event');

  @override
  Future<void> addEvent(CircleEvent event) async => events.put(event.id, event);

  @override
  Future<String> uploadCheckInPhoto({
    required String circleId,
    required String authorUid,
    required String eventId,
    required Uint8List bytes,
  }) async => 'https://memory.local/checkins/$circleId/$authorUid/$eventId.jpg';

  @override
  Stream<List<EventComment>> watchComments(String circleId, String eventId) =>
      comments.watch(
        (Iterable<EventComment> all) =>
            all
                .where(
                  (EventComment c) =>
                      c.circleId == circleId && c.eventId == eventId,
                )
                .toList()
              ..sort(
                (EventComment a, EventComment b) =>
                    b.createdAt.compareTo(a.createdAt),
              ),
      );

  @override
  String newCommentId(String circleId, String eventId) =>
      comments.newId('comment');

  @override
  Future<void> addComment(EventComment comment) async {
    comments.put(comment.id, comment);
    final CircleEvent? parent = events[comment.eventId];
    if (parent != null) {
      events.put(
        parent.id,
        CircleEvent(
          id: parent.id,
          circleId: parent.circleId,
          type: parent.type,
          actorUid: parent.actorUid,
          actorName: parent.actorName,
          createdAt: parent.createdAt,
          actorPhotoUrl: parent.actorPhotoUrl,
          targetUid: parent.targetUid,
          groupName: parent.groupName,
          groupNames: parent.groupNames,
          reactions: parent.reactions,
          commentCount: parent.commentCount + 1,
          message: parent.message,
          photoUrl: parent.photoUrl,
          placeId: parent.placeId,
          placeName: parent.placeName,
          coordinate: parent.coordinate,
          address: parent.address,
          batteryLevel: parent.batteryLevel,
        ),
      );
    }
  }
}
