import '../models/group_event.dart';

/// Eventos operacionais do grupo (chegada, saída, bateria, entrada de membro).
abstract interface class EventRepository {
  Stream<List<GroupEvent>> watchEvents(String groupId, DateTime since);

  Future<void> addEvent(GroupEvent event);

  String newEventId(String groupId);
}
