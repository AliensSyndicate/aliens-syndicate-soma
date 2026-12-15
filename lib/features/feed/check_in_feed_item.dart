import '../../core/utils/geo.dart';
import '../../data/models/circle_event.dart';
import '../../data/models/circle_member.dart';
import '../../data/models/rastro.dart';

enum CheckInReaction {
  like('👍'),
  love('❤️'),
  celebrate('🎉'),
  haha('😂'),
  wow('😮'),
  support('🙌');

  const CheckInReaction(this.emoji);

  final String emoji;

  static CheckInReaction? parse(String? name) {
    if (name == null) return null;
    for (final CheckInReaction r in CheckInReaction.values) {
      if (r.name == name) return r;
    }
    return null;
  }
}

class CheckInFeedItem {
  const CheckInFeedItem({
    required this.id,
    required this.authorUid,
    required this.authorName,
    required this.authorInitials,
    required this.placeName,
    required this.createdAt,
    required this.coordinate,
    this.address,
    this.authorPhotoUrl,
    this.groupName,
    this.groupNames = const <String>[],
    this.reactions = const <String, CheckInReaction>{},
    this.commentCount = 0,
    this.message,
    this.photoUrl,
    this.rastroId,
    this.rastroVideoUrl,
    this.rastroThumbnailUrl,
  });

  final String id;
  final String authorUid;
  final String authorName;
  final String authorInitials;
  final String? authorPhotoUrl;
  final String placeName;
  final String? address;
  final DateTime createdAt;
  final GeoCoordinate coordinate;

  /// Mantido por compatibilidade; prefira [groupNames].
  final String? groupName;

  final List<String> groupNames;

  final Map<String, CheckInReaction> reactions;

  final int commentCount;

  List<String> get resolvedGroupNames {
    if (groupNames.isNotEmpty) return groupNames;
    if (groupName != null && groupName!.trim().isNotEmpty) {
      return <String>[groupName!.trim()];
    }
    return const <String>[];
  }

  final String? message;

  final String? photoUrl;

  /// Reutiliza o mesmo arquivo no Storage da barra de Stories sem duplicar armazenamento.
  final String? rastroId;
  final String? rastroVideoUrl;
  final String? rastroThumbnailUrl;

  /// Usa o ID canônico `rastro-checkin-<rastroId>` para unificar reações e
  /// comentários com o Feed.
  factory CheckInFeedItem.fromRastro(Rastro rastro) => CheckInFeedItem(
    id: 'rastro-checkin-${rastro.id}',
    authorUid: rastro.authorUid,
    authorName: rastro.authorName,
    authorInitials: rastro.authorInitials,
    authorPhotoUrl: rastro.authorPhotoUrl,
    placeName: rastro.placeName ?? '',
    address: rastro.address,
    createdAt: rastro.createdAt,
    coordinate: rastro.coordinate ?? const GeoCoordinate(0, 0),
    rastroId: rastro.id,
    rastroVideoUrl: rastro.videoUrl,
    rastroThumbnailUrl: rastro.thumbnailUrl,
  );

  static CheckInFeedItem? fromEvent(
    CircleEvent event, {
    CircleMember? member,
  }) {
    final GeoCoordinate? coord = event.coordinate;
    if (event.type != CircleEventType.checkIn || coord == null) return null;
    final String name = event.actorName.trim().isNotEmpty
        ? event.actorName.trim()
        : (member?.fullName ?? '');
    final String place =
        (event.placeName != null && event.placeName!.trim().isNotEmpty)
        ? event.placeName!.trim()
        : (event.address != null && event.address!.trim().isNotEmpty)
        ? event.address!.trim()
        : '${coord.latitude.toStringAsFixed(4)}, ${coord.longitude.toStringAsFixed(4)}';
    final Map<String, CheckInReaction> parsedReactions =
        <String, CheckInReaction>{
          for (final MapEntry<String, String> entry in event.reactions.entries)
            if (CheckInReaction.parse(entry.value)
                case final CheckInReaction reaction)
              entry.key: reaction,
        };
    return CheckInFeedItem(
      id: event.id,
      authorUid: event.actorUid,
      authorName: name,
      authorInitials: _initialsOf(name),
      authorPhotoUrl: event.actorPhotoUrl ?? member?.photoUrl,
      placeName: place,
      address: event.address,
      createdAt: event.createdAt,
      coordinate: coord,
      groupNames: event.resolvedGroupNames,
      reactions: parsedReactions,
      commentCount: event.commentCount,
      message: event.message,
      photoUrl: event.photoUrl,
      rastroId: event.rastroId,
      rastroVideoUrl: event.rastroVideoUrl,
      rastroThumbnailUrl: event.rastroThumbnailUrl,
    );
  }

  static String _initialsOf(String name) {
    final List<String> parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((String p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}
