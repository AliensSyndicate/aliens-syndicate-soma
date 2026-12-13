import '../../core/utils/geo.dart';

/// A fix fed to the detector.
class MotionSample {
  const MotionSample(this.coordinate, this.speedMps, this.timestamp);

  final GeoCoordinate coordinate;
  final double speedMps;
  final DateTime timestamp;
}

/// A finished trip.
class DetectedDrive {
  const DetectedDrive({
    required this.startedAt,
    required this.endedAt,
    required this.start,
    required this.end,
    required this.distanceMeters,
    required this.topSpeedMps,
  });

  final DateTime startedAt;
  final DateTime endedAt;
  final GeoCoordinate start;
  final GeoCoordinate end;
  final double distanceMeters;
  final double topSpeedMps;
}

enum DriveState { idle, driving }

/// Detects drives from GPS speed alone.
///
/// A drive starts once speed stays above [startSpeedMps] for
/// [startConfirmation]; it ends when speed stays below [stopSpeedMps] for
/// [stopConfirmation]. Drives shorter than [minDistanceMeters] are dropped.
class DriveDetector {
  DriveDetector({
    this.startSpeedMps = 6.7,
    this.stopSpeedMps = 2.0,
    this.startConfirmation = const Duration(seconds: 30),
    this.stopConfirmation = const Duration(minutes: 3),
    this.minDistanceMeters = 500,
  });

  final double startSpeedMps;
  final double stopSpeedMps;
  final Duration startConfirmation;
  final Duration stopConfirmation;
  final double minDistanceMeters;

  DriveState _state = DriveState.idle;
  MotionSample? _fastSince;
  MotionSample? _slowSince;
  MotionSample? _start;
  MotionSample? _last;
  double _distance = 0;
  double _topSpeed = 0;

  DriveState get state => _state;
  bool get isDriving => _state == DriveState.driving;

  /// Returns a finished drive when this sample ends one.
  DetectedDrive? add(MotionSample sample) {
    final MotionSample? previous = _last;
    _last = sample;
    switch (_state) {
      case DriveState.idle:
        if (sample.speedMps >= startSpeedMps) {
          _fastSince ??= previous ?? sample;
          if (sample.timestamp.difference(_fastSince!.timestamp) >= startConfirmation) {
            _state = DriveState.driving;
            _start = _fastSince;
            _distance = _fastSince!.coordinate.distanceTo(sample.coordinate);
            _topSpeed = sample.speedMps;
            _slowSince = null;
          }
        } else {
          _fastSince = null;
        }
        return null;
      case DriveState.driving:
        if (previous != null) _distance += previous.coordinate.distanceTo(sample.coordinate);
        if (sample.speedMps > _topSpeed) _topSpeed = sample.speedMps;
        if (sample.speedMps < stopSpeedMps) {
          _slowSince ??= sample;
          if (sample.timestamp.difference(_slowSince!.timestamp) >= stopConfirmation) {
            return _finish(_slowSince!);
          }
        } else {
          _slowSince = null;
        }
        return null;
    }
  }

  DetectedDrive? _finish(MotionSample end) {
    final MotionSample start = _start!;
    final double distance = _distance;
    final double top = _topSpeed;
    _state = DriveState.idle;
    _fastSince = null;
    _slowSince = null;
    _start = null;
    _distance = 0;
    _topSpeed = 0;
    if (distance < minDistanceMeters) return null;
    return DetectedDrive(
      startedAt: start.timestamp,
      endedAt: end.timestamp,
      start: start.coordinate,
      end: end.coordinate,
      distanceMeters: distance,
      topSpeedMps: top,
    );
  }
}
