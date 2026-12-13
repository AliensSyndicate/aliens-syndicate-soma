import '../models/location_point.dart';

/// Location history, stored per circle so each circle only
/// sees what the member chose to share with it.
abstract interface class HistoryRepository {
  Future<void> appendPoints(
    String circleId,
    String uid,
    List<LocationPoint> points,
  );

  Future<List<LocationPoint>> fetchPoints(
    String circleId,
    String uid,
    DateTime from,
    DateTime to,
  );
}
