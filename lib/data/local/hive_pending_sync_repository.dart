import 'package:hive/hive.dart';

import '../repositories/pending_sync_repository.dart';
import 'hive_schema.dart';

class HivePendingSyncRepository implements PendingSyncRepository {
  HivePendingSyncRepository()
    : _box = Hive.box<PendingPoint>(HiveSchema.pendingBox);

  /// Pontos mais antigos são descartados acima deste limite (cerca de dois dias de registros).
  static const int maxPending = 2000;

  final Box<PendingPoint> _box;

  @override
  List<PendingPoint> pending() => _box.values.toList();

  @override
  Future<void> enqueue(PendingPoint point) async {
    await _box.put(point.key, point);
    if (_box.length > maxPending) {
      final List<dynamic> keys = _box.keys
          .take(_box.length - maxPending)
          .toList();
      await _box.deleteAll(keys);
    }
  }

  @override
  Future<void> remove(Iterable<String> ids) => _box.deleteAll(ids);
}
