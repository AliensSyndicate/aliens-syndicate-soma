import '../models/circle_event.dart';
import '../repositories/event_repository.dart';
import 'memory_store.dart';

class MemoryEventRepository implements EventRepository {
  final MemoryCollection<CircleEvent> events = MemoryCollection<CircleEvent>();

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
}
