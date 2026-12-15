import '../../core/utils/geo.dart';
import '../../core/utils/map_reader.dart';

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

  final double? headingDegrees;
  final DateTime timestamp;

  /// Momento em que o membro chegou ao local atual (diferente de [timestamp], que é a última coleta).
  final DateTime since;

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
