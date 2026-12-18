import '../../core/utils/geo.dart';
import '../../core/utils/map_reader.dart';

enum GroupEventType {
  arrival,
  departure,
  checkIn,
  lowBattery,
  memberJoined,
  memberLeft,
  driveStarted,
  driveEnded,

  /// Modo Destino (Plus): saiu rumo ao destino, chegou, ou encerrou a viagem.
  destinationDeparted,
  destinationArrived,
  destinationEnded,
  destinationStopped,
  destinationDelayed,

  /// Fallback para eventos de versões desconhecidas por esta versão do app.
  unknown;

  static GroupEventType parse(String? value) =>
      GroupEventType.values.firstWhere(
        (GroupEventType t) => t.name == value,
        orElse: () => GroupEventType.unknown,
      );
}

class GroupEvent {
  const GroupEvent({
    required this.id,
    required this.groupId,
    required this.type,
    required this.actorUid,
    required this.actorName,
    required this.createdAt,
    this.actorPhotoUrl,
    this.targetUid,
    this.groupName,
    this.groupNames = const <String>[],
    this.message,
    this.placeId,
    this.placeName,
    this.coordinate,
    this.address,
    this.batteryLevel,
  });

  final String id;
  final String groupId;
  final GroupEventType type;
  final String actorUid;
  final String actorName;
  final DateTime createdAt;
  final String? actorPhotoUrl;
  final String? targetUid;
  final String? groupName;
  final List<String> groupNames;
  final String? message;
  final String? placeId;
  final String? placeName;
  final GeoCoordinate? coordinate;
  final String? address;
  final int? batteryLevel;

  List<String> get resolvedGroupNames {
    if (groupNames.isNotEmpty) return groupNames;
    if (groupName != null && groupName!.trim().isNotEmpty) {
      return <String>[groupName!.trim()];
    }
    return const <String>[];
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
    'id': id,
    'groupId': groupId,
    'type': type.name,
    'actorUid': actorUid,
    'actorName': actorName,
    'createdAt': createdAt.millisecondsSinceEpoch,
    'actorPhotoUrl': actorPhotoUrl,
    'targetUid': targetUid,
    'groupName': groupName,
    'groupNames': groupNames,
    'message': message,
    'placeId': placeId,
    'placeName': placeName,
    'coordinate': coordinate?.toMap(),
    'address': address,
    'battery': batteryLevel,
  };

  static GroupEvent fromMap(Map<String, dynamic> map) {
    final Map<String, dynamic>? coord = map.mapOrNull('coordinate');
    final List<String> groups = map.strings('groupNames');
    return GroupEvent(
      id: map.str('id'),
      groupId: map.str('groupId'),
      type: GroupEventType.parse(map.strOrNull('type')),
      actorUid: map.str('actorUid'),
      actorName: map.str('actorName'),
      createdAt: map.time('createdAt'),
      actorPhotoUrl: map.strOrNull('actorPhotoUrl'),
      targetUid: map.strOrNull('targetUid'),
      groupName: map.strOrNull('groupName'),
      groupNames: groups,
      message: map.strOrNull('message'),
      placeId: map.strOrNull('placeId'),
      placeName: map.strOrNull('placeName'),
      coordinate: coord == null ? null : GeoCoordinate.fromMap(coord),
      address: map.strOrNull('address'),
      batteryLevel: map.intOrNull('battery'),
    );
  }
}
