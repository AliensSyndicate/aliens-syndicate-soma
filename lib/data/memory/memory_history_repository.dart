import '../models/drive.dart';
import '../models/location_point.dart';
import '../repositories/history_repository.dart';
import 'memory_store.dart';

class MemoryHistoryRepository implements HistoryRepository {
  final MemoryCollection<(String, String, LocationPoint)> points =
      MemoryCollection<(String, String, LocationPoint)>();
  final MemoryCollection<(String, Drive)> drives = MemoryCollection<(String, Drive)>();

  @override
  Future<void> appendPoints(String circleId, String uid, List<LocationPoint> list) async {
    for (final LocationPoint p in list) {
      points.put('$circleId/$uid/${p.id}', (circleId, uid, p));
    }
  }

  @override
  Future<List<LocationPoint>> fetchPoints(String circleId, String uid, DateTime from, DateTime to) async =>
      points.values
          .where(((String, String, LocationPoint) e) =>
              e.$1 == circleId &&
              e.$2 == uid &&
              !e.$3.timestamp.isBefore(from) &&
              e.$3.timestamp.isBefore(to))
          .map(((String, String, LocationPoint) e) => e.$3)
          .toList()
        ..sort((LocationPoint a, LocationPoint b) => a.timestamp.compareTo(b.timestamp));

  @override
  Future<void> saveDrive(String circleId, Drive drive) async => drives.put('$circleId/${drive.id}', (circleId, drive));

  @override
  Stream<List<Drive>> watchDrives(String circleId, String uid, DateTime since) => drives.watch(
        (Iterable<(String, Drive)> all) => all
            .where(((String, Drive) e) => e.$1 == circleId && e.$2.uid == uid && !e.$2.startedAt.isBefore(since))
            .map(((String, Drive) e) => e.$2)
            .toList()
          ..sort((Drive a, Drive b) => b.startedAt.compareTo(a.startedAt)),
      );
}
