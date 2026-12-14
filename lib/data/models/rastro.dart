/// A short (3–5 s), silent, looping video ("Rastro") shared within a group.
///
/// Expires automatically 24 hours after creation (both in Firestore via TTL
/// and in Storage via lifecycle rules) and can be deleted early by its author.
class Rastro {
  const Rastro({
    required this.id,
    required this.circleId,
    required this.authorUid,
    required this.authorName,
    required this.videoUrl,
    required this.storagePath,
    required this.durationMs,
    required this.createdAt,
    required this.expiresAt,
    this.authorPhotoUrl,
    this.placeName,
  });

  final String id;
  final String circleId;
  final String authorUid;
  final String authorName;
  final String? authorPhotoUrl;
  final String videoUrl;
  final String storagePath;
  final int durationMs;
  final DateTime createdAt;
  final DateTime expiresAt;
  final String? placeName;

  Duration get duration => Duration(milliseconds: durationMs);

  /// First name shown under the avatar in the Stories strip.
  String get authorFirstName {
    final String trimmed = authorName.trim();
    if (trimmed.isEmpty) return '?';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  /// Up to two uppercase initials used when no profile photo is set.
  String get authorInitials {
    final List<String> parts = authorName
        .trim()
        .split(RegExp(r'\s+'))
        .where((String p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  bool isExpiredAt(DateTime now) => !expiresAt.isAfter(now);

  Map<String, dynamic> toMap() => <String, dynamic>{
    'id': id,
    'circleId': circleId,
    'authorUid': authorUid,
    'authorName': authorName,
    if (authorPhotoUrl != null) 'authorPhotoUrl': authorPhotoUrl,
    'videoUrl': videoUrl,
    'storagePath': storagePath,
    'durationMs': durationMs,
    'createdAt': createdAt.millisecondsSinceEpoch,
    'expiresAt': expiresAt.millisecondsSinceEpoch,
    if (placeName != null) 'placeName': placeName,
  };

  factory Rastro.fromMap(Map<String, dynamic> map) => Rastro(
    id: map['id'] as String,
    circleId: map['circleId'] as String,
    authorUid: map['authorUid'] as String,
    authorName: (map['authorName'] as String?) ?? '',
    authorPhotoUrl: map['authorPhotoUrl'] as String?,
    videoUrl: (map['videoUrl'] as String?) ?? '',
    storagePath: (map['storagePath'] as String?) ?? '',
    durationMs: (map['durationMs'] as num?)?.toInt() ?? 0,
    createdAt: DateTime.fromMillisecondsSinceEpoch(
      (map['createdAt'] as num).toInt(),
    ),
    expiresAt: DateTime.fromMillisecondsSinceEpoch(
      (map['expiresAt'] as num).toInt(),
    ),
    placeName: map['placeName'] as String?,
  );
}
