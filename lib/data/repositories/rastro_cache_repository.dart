import '../models/rastro.dart';

/// Metadata for a locally cached Rastro MP4 video file tracked in Hive.
class CachedRastroFile {
  const CachedRastroFile({
    required this.rastroId,
    required this.videoUrl,
    required this.localPath,
    required this.sizeBytes,
    required this.cachedAt,
    required this.lastAccessedAt,
    this.expiresAt,
  });

  final String rastroId;
  final String videoUrl;
  final String localPath;
  final int sizeBytes;
  final DateTime cachedAt;
  final DateTime lastAccessedAt;
  final DateTime? expiresAt;

  CachedRastroFile touch(DateTime now) => CachedRastroFile(
    rastroId: rastroId,
    videoUrl: videoUrl,
    localPath: localPath,
    sizeBytes: sizeBytes,
    cachedAt: cachedAt,
    lastAccessedAt: now,
    expiresAt: expiresAt,
  );

  Map<String, dynamic> toMap() => <String, dynamic>{
    'rastroId': rastroId,
    'videoUrl': videoUrl,
    'localPath': localPath,
    'sizeBytes': sizeBytes,
    'cachedAt': cachedAt.millisecondsSinceEpoch,
    'lastAccessedAt': lastAccessedAt.millisecondsSinceEpoch,
    if (expiresAt != null) 'expiresAt': expiresAt!.millisecondsSinceEpoch,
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
