import '../models/circle_event.dart';
import '../models/event_comment.dart';

abstract interface class EventRepository {
  Stream<List<CircleEvent>> watchEvents(String circleId, DateTime since);

  Future<void> addEvent(CircleEvent event);

  String newEventId(String circleId);

  Stream<List<EventComment>> watchComments(String circleId, String eventId);

  String newCommentId(String circleId, String eventId);

  Future<void> addComment(EventComment comment);
}
