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
    this.headingDegrees,
    this.batteryLevel,
    this.isCharging = false,
    this.address,
    this.placeId,
    this.placeName,
  });

  final GeoCoordinate coordinate;
  final double accuracyMeters;
  final double speedMps;

  /// Direction of travel in degrees clockwise from north (0..360), or null
  /// when the device did not report a valid heading.
  final double? headingDegrees;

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

  MemberLocation copyWith({
    double? headingDegrees,
    String? address,
    String? placeId,
    String? placeName,
    bool clearPlace = false,
    DateTime? since,
  }) => MemberLocation(
    coordinate: coordinate,
    accuracyMeters: accuracyMeters,
    speedMps: speedMps,
    headingDegrees: headingDegrees ?? this.headingDegrees,
    timestamp: timestamp,
    since: since ?? this.since,
    batteryLevel: batteryLevel,
    isCharging: isCharging,
    address: address ?? this.address,
    placeId: clearPlace ? null : (placeId ?? this.placeId),
    placeName: clearPlace ? null : (placeName ?? this.placeName),
  );

  Map<String, dynamic> toMap() => <String, dynamic>{
    ...coordinate.toMap(),
    'accuracy': accuracyMeters,
    'speed': speedMps,
    if (headingDegrees != null) 'heading': headingDegrees,
    'timestamp': timestamp.millisecondsSinceEpoch,
    'since': since.millisecondsSinceEpoch,
    'battery': batteryLevel,
    'charging': isCharging,
    'address': address,
    'placeId': placeId,
    'placeName': placeName,
  };

  static MemberLocation fromMap(Map<String, dynamic> map) => MemberLocation(
    coordinate: GeoCoordinate.fromMap(map),
    accuracyMeters: map.dbl('accuracy'),
    speedMps: map.dbl('speed'),
    headingDegrees: map.dblOrNull('heading'),
    timestamp: map.time('timestamp'),
    since: map.time('since'),
    batteryLevel: map.intOrNull('battery'),
    isCharging: map.boolean('charging'),
    address: map.strOrNull('address'),
    placeId: map.strOrNull('placeId'),
    placeName: map.strOrNull('placeName'),
  );
}
