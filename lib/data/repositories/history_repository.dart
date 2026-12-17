import '../models/location_point.dart';

/// Histórico de localização (recurso Plus), armazenado por grupo para isolar o que foi compartilhado com cada grupo.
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

  /// Apaga todo o histórico de [uid] neste grupo (só a própria pessoa pode).
  Future<void> deleteAll(String groupId, String uid);
}
