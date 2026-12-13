import '../../core/utils/geo.dart';
import '../../core/utils/map_reader.dart';

/// A trip detected from the member's own movement.
class Drive {
  const Drive({
    required this.id,
    required this.uid,
    required this.startedAt,
    required this.endedAt,
    required this.distanceMeters,
    required this.topSpeedMps,
    required this.start,
    required this.end,
    this.startAddress,
    this.endAddress,
  });

  final String id;
  final String uid;
  final DateTime startedAt;
  final DateTime endedAt;
  final double distanceMeters;
  final double topSpeedMps;
  final GeoCoordinate start;
  final GeoCoordinate end;
  final String? startAddress;
  final String? endAddress;

  Duration get duration => endedAt.difference(startedAt);

  Map<String, dynamic> toMap() => <String, dynamic>{
        'id': id,
        'uid': uid,
        'startedAt': startedAt.millisecondsSinceEpoch,
        'endedAt': endedAt.millisecondsSinceEpoch,
        'distance': distanceMeters,
        'topSpeed': topSpeedMps,
        'start': start.toMap(),
        'end': end.toMap(),
        'startAddress': startAddress,
        'endAddress': endAddress,
      };

  static Drive fromMap(Map<String, dynamic> map) => Drive(
        id: map.str('id'),
        uid: map.str('uid'),
        startedAt: map.time('startedAt'),
        endedAt: map.time('endedAt'),
        distanceMeters: map.dbl('distance'),
        topSpeedMps: map.dbl('topSpeed'),
        start: GeoCoordinate.fromMap(map.mapOrNull('start') ?? const <String, dynamic>{'lat': 0, 'lng': 0}),
        end: GeoCoordinate.fromMap(map.mapOrNull('end') ?? const <String, dynamic>{'lat': 0, 'lng': 0}),
        startAddress: map.strOrNull('startAddress'),
        endAddress: map.strOrNull('endAddress'),
      );
}
