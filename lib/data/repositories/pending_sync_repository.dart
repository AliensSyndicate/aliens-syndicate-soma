import '../models/location_point.dart';

/// History points captured while offline, kept on device until uploaded.
abstract interface class PendingSyncRepository {
  List<PendingPoint> pending();

  Future<void> enqueue(PendingPoint point);

  Future<void> remove(Iterable<String> ids);
}

class PendingPoint {
  const PendingPoint({
    required this.circleId,
    required this.uid,
    required this.point,
  });

  final String circleId;
  final String uid;
  final LocationPoint point;

  String get key => '${circleId}_${point.id}';
}
