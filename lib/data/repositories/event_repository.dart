import '../models/circle_event.dart';

abstract interface class EventRepository {
  Stream<List<CircleEvent>> watchEvents(String circleId, DateTime since);

  Future<void> addEvent(CircleEvent event);

  String newEventId(String circleId);
}
