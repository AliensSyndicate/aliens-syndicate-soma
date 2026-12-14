import '../../core/utils/map_reader.dart';

/// One comment or direct reply on a check-in event.
///
/// Nesting is capped at a single level: top-level comments have
/// `parentCommentId == null`; replies always point to a top-level comment's id.
class EventComment {
  const EventComment({
    required this.id,
    required this.circleId,
    required this.eventId,
    required this.authorUid,
    required this.authorName,
    required this.text,
    required this.createdAt,
    this.authorPhotoUrl,
    this.parentCommentId,
  });

  final String id;
  final String circleId;
  final String eventId;
  final String authorUid;
  final String authorName;
  final String? authorPhotoUrl;
  final String text;
  final DateTime createdAt;

  /// Null for a top-level comment; set to the parent comment's id for a reply.
  final String? parentCommentId;

  bool get isReply => parentCommentId != null && parentCommentId!.isNotEmpty;

  String get authorInitials {
    final List<String> parts = authorName
        .trim()
        .split(RegExp(r'\s+'))
        .where((String p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
    'id': id,
    'circleId': circleId,
    'eventId': eventId,
    'authorUid': authorUid,
    'authorName': authorName,
    'authorPhotoUrl': authorPhotoUrl,
    'text': text,
    'createdAt': createdAt.millisecondsSinceEpoch,
    'parentCommentId': parentCommentId,
  };

  static EventComment fromMap(Map<String, dynamic> map) => EventComment(
    id: map.str('id'),
    circleId: map.str('circleId'),
    eventId: map.str('eventId'),
    authorUid: map.str('authorUid'),
    authorName: map.str('authorName'),
    authorPhotoUrl: map.strOrNull('authorPhotoUrl'),
    text: map.str('text'),
    createdAt: map.time('createdAt'),
    parentCommentId: map.strOrNull('parentCommentId'),
  );
}
