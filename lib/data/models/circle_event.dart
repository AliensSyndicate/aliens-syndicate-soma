import '../../core/utils/geo.dart';
import '../../core/utils/map_reader.dart';

enum CircleEventType {
  arrival,
  departure,
  checkIn,
  lowBattery,
  memberJoined,
  memberLeft,
  driveStarted,
  driveEnded,

  /// An event written by a newer or older version that this one does not know.
  unknown;

  static CircleEventType parse(String? value) => CircleEventType.values.firstWhere(
        (CircleEventType t) => t.name == value,
        orElse: () => CircleEventType.unknown,
      );
}

/// Something that happened in a circle and may produce a notification.
class CircleEvent {
  const CircleEvent({
    required this.id,
    required this.circleId,
    required this.type,
    required this.actorUid,
    required this.actorName,
    required this.createdAt,
    this.placeId,
    this.placeName,
    this.coordinate,
    this.address,
    this.batteryLevel,
  });

  final String id;
  final String circleId;
  final CircleEventType type;
  final String actorUid;
  final String actorName;
  final DateTime createdAt;
  final String? placeId;
  final String? placeName;
  final GeoCoordinate? coordinate;
  final String? address;
  final int? batteryLevel;

  Map<String, dynamic> toMap() => <String, dynamic>{
        'id': id,
        'circleId': circleId,
        'type': type.name,
        'actorUid': actorUid,
        'actorName': actorName,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'placeId': placeId,
        'placeName': placeName,
        'coordinate': coordinate?.toMap(),
        'address': address,
        'battery': batteryLevel,
      };

  static CircleEvent fromMap(Map<String, dynamic> map) {
    final Map<String, dynamic>? coord = map.mapOrNull('coordinate');
    return CircleEvent(
      id: map.str('id'),
      circleId: map.str('circleId'),
      type: CircleEventType.parse(map.strOrNull('type')),
      actorUid: map.str('actorUid'),
      actorName: map.str('actorName'),
      createdAt: map.time('createdAt'),
      placeId: map.strOrNull('placeId'),
      placeName: map.strOrNull('placeName'),
      coordinate: coord == null ? null : GeoCoordinate.fromMap(coord),
      address: map.strOrNull('address'),
      batteryLevel: map.intOrNull('battery'),
    );
  }
}
