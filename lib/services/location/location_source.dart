import '../../core/utils/geo.dart';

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
  serviceDisabled,
  denied,
  deniedForever,
  whileInUse,
  always,
}

/// [standard] economiza bateria e escritas; [live] usa alta frequência
/// (5 m / 2 s) quando outro membro seleciona a pessoa no mapa.
enum LocationTrackingMode { standard, live }

abstract interface class LocationSource {
  Future<LocationAccess> checkAccess();

  /// Solicita permissão de localização, promovendo para "Sempre" quando possível.
  Future<LocationAccess> requestAccess();

  Future<LocationFix?> currentFix();

  Stream<LocationFix> fixes({LocationTrackingMode mode = LocationTrackingMode.standard});

  Future<void> openSettings();
}
