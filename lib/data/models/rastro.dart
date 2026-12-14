import '../../core/utils/geo.dart';
import '../../core/utils/map_reader.dart';

/// A short (3 s), silent, 720p@15fps looping microvideo ("Rastro") linked to
/// the author's location and shared within a private group.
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
    this.address,
    this.coordinate,
    this.width,
    this.height,
    this.fps,
    this.bitrateBps,
    this.sizeBytes,
    this.eventId,
    this.thumbnailUrl,
    this.thumbnailPath,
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
  final String? address;
  final GeoCoordinate? coordinate;
  final int? width;
  final int? height;
  final int? fps;
  final int? bitrateBps;
  final int? sizeBytes;
  final String? eventId;

  /// First frame of the video (JPEG), generated on the author's device while
  /// the video is processed. Shown instantly while the video is prepared.
  final String? thumbnailUrl;
  final String? thumbnailPath;

  /// Version of the video file, used with [id] to key the local media cache.
  ///
  /// Rastros are immutable once published, so the version only has to change
  /// if the file itself is replaced. It is derived from the video's storage
  /// path (the URL without its query/token), which is the same wherever the
  /// Rastro is built from (Firestore, Hive, a check-in) and never drifts with
  /// timestamps or refreshed download tokens.
  String get cacheVersion {
    final Uri? uri = Uri.tryParse(videoUrl);
    final String source = uri == null || uri.path.isEmpty ? videoUrl : uri.path;
    int hash = 0x811c9dc5; // FNV-1a, stable across runs and platforms.
    for (final int unit in source.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xFFFFFFFF;
    }
    return hash.toRadixString(36);
  }

  bool get hasThumbnail => thumbnailUrl != null && thumbnailUrl!.isNotEmpty;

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
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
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
    if (address != null) 'address': address,
    if (coordinate != null) 'coordinate': coordinate!.toMap(),
    if (width != null) 'width': width,
    if (height != null) 'height': height,
    if (fps != null) 'fps': fps,
    if (bitrateBps != null) 'bitrateBps': bitrateBps,
    if (sizeBytes != null) 'sizeBytes': sizeBytes,
    if (eventId != null) 'eventId': eventId,
    if (thumbnailUrl != null) 'thumbnailUrl': thumbnailUrl,
    if (thumbnailPath != null) 'thumbnailPath': thumbnailPath,
  };

  factory Rastro.fromMap(Map<String, dynamic> map) {
    final Map<String, dynamic>? coord = map.mapOrNull('coordinate');
    return Rastro(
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
      address: map['address'] as String?,
      coordinate: coord == null ? null : GeoCoordinate.fromMap(coord),
      width: (map['width'] as num?)?.toInt(),
      height: (map['height'] as num?)?.toInt(),
      fps: (map['fps'] as num?)?.toInt(),
      bitrateBps: (map['bitrateBps'] as num?)?.toInt(),
      sizeBytes: (map['sizeBytes'] as num?)?.toInt(),
      eventId: map['eventId'] as String?,
      thumbnailUrl: map['thumbnailUrl'] as String?,
      thumbnailPath: map['thumbnailPath'] as String?,
    );
  }
}
