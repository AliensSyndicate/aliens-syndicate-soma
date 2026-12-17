import '../models/location_point.dart';

abstract interface class PendingSyncRepository {
  List<PendingPoint> pending();

  Future<void> enqueue(PendingPoint point);

  Future<void> remove(Iterable<String> ids);
}

class PendingPoint {
  const PendingPoint({
    required this.groupId,
    required this.uid,
    required this.point,
  });

  final String groupId;
  final String uid;
  final LocationPoint point;

  String get key => '${groupId}_${point.id}';
}
