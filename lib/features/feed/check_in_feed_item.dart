import '../../core/utils/geo.dart';
import '../../data/models/circle_event.dart';
import '../../data/models/circle_member.dart';
import '../../data/models/rastro.dart';

/// Six reactions supported on a check-in card, rendered with real emojis.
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

/// A single check-in post shown in the vertical Feed over the map.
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

  /// Optional single group tag (kept for compatibility; prefer [groupNames]).
  final String? groupName;

  /// Zero, one, or multiple group tags shown under the author's name.
  final List<String> groupNames;

  /// Reactions keyed by member uid.
  final Map<String, CheckInReaction> reactions;

  /// Number of comments on this check-in.
  final int commentCount;

  List<String> get resolvedGroupNames {
    if (groupNames.isNotEmpty) return groupNames;
    if (groupName != null && groupName!.trim().isNotEmpty) {
      return <String>[groupName!.trim()];
    }
    return const <String>[];
  }

  /// Optional note written with the check-in.
  final String? message;

  /// Optional photo thumbnail attached to the check-in.
  final String? photoUrl;

  /// Optional Rastro microvideo attached to this check-in (reuses the same
  /// Firebase Storage file as the Stories strip without duplicating storage).
  final String? rastroId;
  final String? rastroVideoUrl;
  final String? rastroThumbnailUrl;

  /// Item standing for a Rastro that has no check-in card (published without
  /// location, or a sample). It uses the canonical id of a Rastro's check-in
  /// (`rastro-checkin-<rastroId>`), so reactions and comments of a Rastro are
  /// always the same thread, with or without a card in the Feed.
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

  /// Builds a feed item from a stored [CircleEvent] check-in.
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
