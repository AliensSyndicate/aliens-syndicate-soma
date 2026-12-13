import '../../core/utils/geo.dart';

/// A position fix from the device.
class LocationFix {
  const LocationFix({
    required this.coordinate,
    required this.accuracyMeters,
    required this.speedMps,
    required this.headingDegrees,
    required this.timestamp,
  });

  final GeoCoordinate coordinate;
  final double accuracyMeters;
  final double speedMps;
  final double headingDegrees;
  final DateTime timestamp;
}

enum LocationAccess {
  /// Location services are switched off on the device.
  serviceDisabled,
  denied,
  deniedForever,
  whileInUse,
  always,
}

/// Tracking cadence for the device GPS stream.
///
/// [standard] saves battery and backend writes while no one is actively
/// following this person. [live] switches to high-precision, high-frequency
/// updates (5 m / 2 s) while a circle member has this person selected on the map.
enum LocationTrackingMode { standard, live }

/// Device location provider. Implementations: geolocator (real device) and a
/// scripted source used only by the automated self-test.
abstract interface class LocationSource {
  Future<LocationAccess> checkAccess();

  /// Asks the system for location permission ("Always" when possible).
  Future<LocationAccess> requestAccess();

  Future<LocationFix?> currentFix();

  /// Continuous updates, including in the background where the platform
  /// allows it.
  Stream<LocationFix> fixes({LocationTrackingMode mode = LocationTrackingMode.standard});

  Future<void> openSettings();
}
