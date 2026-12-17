import '../models/circle_event.dart';

/// Eventos operacionais do grupo (chegada, saída, bateria, entrada de membro).
abstract interface class EventRepository {
  Stream<List<CircleEvent>> watchEvents(String circleId, DateTime since);

  Future<void> addEvent(CircleEvent event);

  String newEventId(String circleId);
}
