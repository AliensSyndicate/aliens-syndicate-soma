import '../../core/utils/geo.dart';
import '../../core/utils/map_reader.dart';

/// One stored fix of a member's location history.
class LocationPoint {
  const LocationPoint({
    required this.id,
    required this.coordinate,
    required this.accuracyMeters,
    required this.speedMps,
    required this.timestamp,
    this.batteryLevel,
    this.address,
  });

  final String id;
  final GeoCoordinate coordinate;
  final double accuracyMeters;
  final double speedMps;
  final DateTime timestamp;
  final int? batteryLevel;
  final String? address;

  Map<String, dynamic> toMap() => <String, dynamic>{
        'id': id,
        ...coordinate.toMap(),
        'accuracy': accuracyMeters,
        'speed': speedMps,
        'timestamp': timestamp.millisecondsSinceEpoch,
        'battery': batteryLevel,
        'address': address,
      };

  static LocationPoint fromMap(Map<String, dynamic> map) => LocationPoint(
        id: map.str('id'),
        coordinate: GeoCoordinate.fromMap(map),
        accuracyMeters: map.dbl('accuracy'),
        speedMps: map.dbl('speed'),
        timestamp: map.time('timestamp'),
        batteryLevel: map.intOrNull('battery'),
        address: map.strOrNull('address'),
      );
}
