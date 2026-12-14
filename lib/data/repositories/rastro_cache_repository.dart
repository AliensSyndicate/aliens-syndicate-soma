import '../models/rastro.dart';

/// Metadata for a locally cached Rastro (MP4 + first-frame thumbnail) tracked
/// in Hive. One entry per Rastro [rastroId] and [version].
class CachedRastroFile {
  const CachedRastroFile({
    required this.rastroId,
    required this.videoUrl,
    required this.localPath,
    required this.sizeBytes,
    required this.cachedAt,
    required this.lastAccessedAt,
    this.expiresAt,
    this.circleId,
    this.version,
    this.thumbnailPath,
    this.thumbnailBytes = 0,
  });

  final String rastroId;
  final String videoUrl;
  final String localPath;
  final int sizeBytes;
  final DateTime cachedAt;
  final DateTime lastAccessedAt;
  final DateTime? expiresAt;
  final String? circleId;

  /// Version of the remote file this entry was downloaded from.
  final String? version;
  final String? thumbnailPath;
  final int thumbnailBytes;

  /// Disk usage of this entry (video + thumbnail).
  int get totalBytes => sizeBytes + thumbnailBytes;

  CachedRastroFile copyWith({
    String? localPath,
    int? sizeBytes,
    DateTime? lastAccessedAt,
    String? thumbnailPath,
    int? thumbnailBytes,
  }) => CachedRastroFile(
    rastroId: rastroId,
    videoUrl: videoUrl,
    localPath: localPath ?? this.localPath,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    cachedAt: cachedAt,
    lastAccessedAt: lastAccessedAt ?? this.lastAccessedAt,
    expiresAt: expiresAt,
    circleId: circleId,
    version: version,
    thumbnailPath: thumbnailPath ?? this.thumbnailPath,
    thumbnailBytes: thumbnailBytes ?? this.thumbnailBytes,
  );

  CachedRastroFile touch(DateTime now) => copyWith(lastAccessedAt: now);

  Map<String, dynamic> toMap() => <String, dynamic>{
    'rastroId': rastroId,
    'videoUrl': videoUrl,
    'localPath': localPath,
    'sizeBytes': sizeBytes,
    'cachedAt': cachedAt.millisecondsSinceEpoch,
    'lastAccessedAt': lastAccessedAt.millisecondsSinceEpoch,
    if (expiresAt != null) 'expiresAt': expiresAt!.millisecondsSinceEpoch,
    if (circleId != null) 'circleId': circleId,
    if (version != null) 'version': version,
    if (thumbnailPath != null) 'thumbnailPath': thumbnailPath,
    if (thumbnailBytes > 0) 'thumbnailBytes': thumbnailBytes,
  };

  factory CachedRastroFile.fromMap(Map<String, dynamic> map) => CachedRastroFile(
    rastroId: map['rastroId'] as String,
    videoUrl: map['videoUrl'] as String,
    localPath: map['localPath'] as String,
    sizeBytes: (map['sizeBytes'] as num?)?.toInt() ?? 0,
    cachedAt: DateTime.fromMillisecondsSinceEpoch(
      (map['cachedAt'] as num).toInt(),
    ),
    lastAccessedAt: DateTime.fromMillisecondsSinceEpoch(
      (map['lastAccessedAt'] as num).toInt(),
    ),
    expiresAt: map['expiresAt'] == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(
            (map['expiresAt'] as num).toInt(),
          ),
    circleId: map['circleId'] as String?,
    version: map['version'] as String?,
    thumbnailPath: map['thumbnailPath'] as String?,
    thumbnailBytes: (map['thumbnailBytes'] as num?)?.toInt() ?? 0,
  );
}

/// Local cache contract for Rastro metadata, seen state, and downloaded video
/// file index (backed by Hive in production, in-memory in tests).
abstract interface class RastroCacheRepository {
  List<Rastro> cachedRastros(String circleId);

  Future<void> saveRastros(String circleId, List<Rastro> rastros);

  Set<String> seenIds();

  Future<void> markSeen(String rastroId);

  CachedRastroFile? cachedFile(String rastroId);

  List<CachedRastroFile> allCachedFiles();

  Future<void> saveCachedFile(CachedRastroFile entry);

  Future<void> removeCachedFile(String rastroId);

  Future<void> clear();
}
