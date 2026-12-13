import '../../core/utils/geo.dart';
import '../../core/utils/map_reader.dart';

/// The last known position of a member as published to a circle.
class MemberLocation {
  const MemberLocation({
    required this.coordinate,
    required this.accuracyMeters,
    required this.speedMps,
    required this.timestamp,
    required this.since,
    this.batteryLevel,
    this.isCharging = false,
    this.address,
    this.placeId,
    this.placeName,
    this.isDriving = false,
  });

  final GeoCoordinate coordinate;
  final double accuracyMeters;
  final double speedMps;

  /// When this fix was taken.
  final DateTime timestamp;

  /// When the member arrived at the current spot (used for "Since 3:42 PM").
  final DateTime since;

  /// 0..100, null when unknown.
  final int? batteryLevel;
  final bool isCharging;
  final String? address;
  final String? placeId;
  final String? placeName;
  final bool isDriving;

  MemberLocation copyWith({
    String? address,
    String? placeId,
    String? placeName,
    bool clearPlace = false,
    DateTime? since,
    bool? isDriving,
  }) =>
      MemberLocation(
        coordinate: coordinate,
        accuracyMeters: accuracyMeters,
        speedMps: speedMps,
        timestamp: timestamp,
        since: since ?? this.since,
        batteryLevel: batteryLevel,
        isCharging: isCharging,
        address: address ?? this.address,
        placeId: clearPlace ? null : (placeId ?? this.placeId),
        placeName: clearPlace ? null : (placeName ?? this.placeName),
        isDriving: isDriving ?? this.isDriving,
      );

  Map<String, dynamic> toMap() => <String, dynamic>{
        ...coordinate.toMap(),
        'accuracy': accuracyMeters,
        'speed': speedMps,
        'timestamp': timestamp.millisecondsSinceEpoch,
        'since': since.millisecondsSinceEpoch,
        'battery': batteryLevel,
        'charging': isCharging,
        'address': address,
        'placeId': placeId,
        'placeName': placeName,
        'driving': isDriving,
      };

  static MemberLocation fromMap(Map<String, dynamic> map) => MemberLocation(
        coordinate: GeoCoordinate.fromMap(map),
        accuracyMeters: map.dbl('accuracy'),
        speedMps: map.dbl('speed'),
        timestamp: map.time('timestamp'),
        since: map.time('since'),
        batteryLevel: map.intOrNull('battery'),
        isCharging: map.boolean('charging'),
        address: map.strOrNull('address'),
        placeId: map.strOrNull('placeId'),
        placeName: map.strOrNull('placeName'),
        isDriving: map.boolean('driving'),
      );
}
