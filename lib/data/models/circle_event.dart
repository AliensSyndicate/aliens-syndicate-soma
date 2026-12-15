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
  commentReply,

  /// An event written by a newer or older version that this one does not know.
  unknown;

  static CircleEventType parse(String? value) =>
      CircleEventType.values.firstWhere(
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
    this.actorPhotoUrl,
    this.targetUid,
    this.targetEventId,
    this.groupName,
    this.groupNames = const <String>[],
    this.reactions = const <String, String>{},
    this.commentCount = 0,
    this.message,
    this.photoUrl,
    this.rastroId,
    this.rastroVideoUrl,
    this.rastroThumbnailUrl,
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
  final String? actorPhotoUrl;
  final String? targetUid;
  final String? targetEventId;
  final String? groupName;
  final List<String> groupNames;
  final Map<String, String> reactions;
  final int commentCount;
  final String? message;
  final String? photoUrl;
  final String? rastroId;
  final String? rastroVideoUrl;
  final String? rastroThumbnailUrl;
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
    'circleId': circleId,
    'type': type.name,
    'actorUid': actorUid,
    'actorName': actorName,
    'createdAt': createdAt.millisecondsSinceEpoch,
    'actorPhotoUrl': actorPhotoUrl,
    'targetUid': targetUid,
    if (targetEventId != null) 'targetEventId': targetEventId,
    'groupName': groupName,
    'groupNames': groupNames,
    'reactions': reactions,
    'commentCount': commentCount,
    'message': message,
    'photoUrl': photoUrl,
    if (rastroId != null) 'rastroId': rastroId,
    if (rastroVideoUrl != null) 'rastroVideoUrl': rastroVideoUrl,
    if (rastroThumbnailUrl != null) 'rastroThumbnailUrl': rastroThumbnailUrl,
    'placeId': placeId,
    'placeName': placeName,
    'coordinate': coordinate?.toMap(),
    'address': address,
    'battery': batteryLevel,
  };

  static CircleEvent fromMap(Map<String, dynamic> map) {
    final Map<String, dynamic>? coord = map.mapOrNull('coordinate');
    final List<String> groups = map.strings('groupNames');
    final Map<String, dynamic>? rawReactions = map.mapOrNull('reactions');
    final Map<String, String> reactions = rawReactions == null
        ? const <String, String>{}
        : <String, String>{
            for (final MapEntry<String, dynamic> entry in rawReactions.entries)
              if (entry.value is String) entry.key: entry.value as String,
          };
    return CircleEvent(
      id: map.str('id'),
      circleId: map.str('circleId'),
      type: CircleEventType.parse(map.strOrNull('type')),
      actorUid: map.str('actorUid'),
      actorName: map.str('actorName'),
      createdAt: map.time('createdAt'),
      actorPhotoUrl: map.strOrNull('actorPhotoUrl'),
      targetUid: map.strOrNull('targetUid'),
      targetEventId: map.strOrNull('targetEventId'),
      groupName: map.strOrNull('groupName'),
      groupNames: groups,
      reactions: reactions,
      commentCount: map.integer('commentCount'),
      message: map.strOrNull('message'),
      photoUrl: map.strOrNull('photoUrl'),
      rastroId: map.strOrNull('rastroId'),
      rastroVideoUrl: map.strOrNull('rastroVideoUrl'),
      rastroThumbnailUrl: map.strOrNull('rastroThumbnailUrl'),
      placeId: map.strOrNull('placeId'),
      placeName: map.strOrNull('placeName'),
      coordinate: coord == null ? null : GeoCoordinate.fromMap(coord),
      address: map.strOrNull('address'),
      batteryLevel: map.intOrNull('battery'),
    );
  }
}
