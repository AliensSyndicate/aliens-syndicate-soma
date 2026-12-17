import '../models/location_point.dart';

/// Histórico armazenado por círculo para isolar o que foi compartilhado com cada grupo.
abstract interface class HistoryRepository {
  Future<void> appendPoints(
    String groupId,
    String uid,
    List<LocationPoint> points,
  );

  Future<List<LocationPoint>> fetchPoints(
    String groupId,
    String uid,
    DateTime from,
    DateTime to,
  );
}
