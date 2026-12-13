import '../models/drive.dart';
import '../models/location_point.dart';

/// Location history and detected drives, stored per circle so each circle only
/// sees what the member chose to share with it.
abstract interface class HistoryRepository {
  Future<void> appendPoints(String circleId, String uid, List<LocationPoint> points);

  Future<List<LocationPoint>> fetchPoints(String circleId, String uid, DateTime from, DateTime to);

  Future<void> saveDrive(String circleId, Drive drive);

  Stream<List<Drive>> watchDrives(String circleId, String uid, DateTime since);
}
