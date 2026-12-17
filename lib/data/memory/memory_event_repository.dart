import '../models/group_event.dart';
import '../repositories/event_repository.dart';
import 'memory_store.dart';

class MemoryEventRepository implements EventRepository {
  final MemoryCollection<GroupEvent> events = MemoryCollection<GroupEvent>();

  @override
  Stream<List<GroupEvent>> watchEvents(String groupId, DateTime since) =>
      events.watch(
        (Iterable<GroupEvent> all) =>
            all
                .where(
                  (GroupEvent e) =>
                      e.groupId == groupId && !e.createdAt.isBefore(since),
                )
                .toList()
              ..sort(
                (GroupEvent a, GroupEvent b) =>
                    b.createdAt.compareTo(a.createdAt),
              ),
      );

  @override
  String newEventId(String groupId) => events.newId('event');

  @override
  Future<void> addEvent(GroupEvent event) async => events.put(event.id, event);
}
