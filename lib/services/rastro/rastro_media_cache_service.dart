import 'dart:async';
import 'dart:io';

import '../../data/models/rastro.dart';
import '../../data/repositories/rastro_cache_repository.dart';

/// Independent local disk + Hive cache for Rastro MP4 microvideos.
///
/// - Avoids duplicate downloads by deduplicating in-flight requests and
///   serving already cached files directly from disk.
/// - Supports controlled, bounded prefetching (never downloading the entire
///   Feed at once).
/// - Evicts expired (>24h) and least-recently-used files to keep disk usage
///   bounded.
class RastroMediaCacheService {
  RastroMediaCacheService({
    required RastroCacheRepository cache,
    Directory? cacheDirectory,
    HttpClient? httpClient,
    DateTime Function()? clock,
    this.maxCacheBytes = 32 * 1024 * 1024,
    this.maxCachedFiles = 64,
  }) : _cache = cache,
       _cacheDir =
           cacheDirectory ??
           Directory('${Directory.systemTemp.path}/bruci_rastro_cache'),
       _http = httpClient ?? HttpClient(),
       _clock = clock ?? DateTime.now;

  final RastroCacheRepository _cache;
  final Directory _cacheDir;
  final HttpClient _http;
  final DateTime Function() _clock;
  final int maxCacheBytes;
  final int maxCachedFiles;

  final Map<String, Future<File?>> _inFlight = <String, Future<File?>>{};
  bool _prefetching = false;
  bool _disposed = false;

  /// Returns the cached local [File] synchronously if it exists on disk.
  File? peekCachedFile(String rastroId, {String? expectedUrl}) {
    final CachedRastroFile? entry = _cache.cachedFile(rastroId);
    if (entry == null) return null;
    if (expectedUrl != null && entry.videoUrl != expectedUrl) return null;
    final File file = File(entry.localPath);
    if (!file.existsSync()) return null;
    return file;
  }

  /// Resolves a Rastro video to a local cached [File], downloading it once if
  /// not already cached. Returns `null` for non-HTTP URLs or download errors.
  Future<File?> resolveVideoFile({
    required String rastroId,
    required String videoUrl,
    DateTime? expiresAt,
  }) async {
    if (_disposed) return null;
    final File? existing = peekCachedFile(rastroId, expectedUrl: videoUrl);
    if (existing != null) {
      final CachedRastroFile? entry = _cache.cachedFile(rastroId);
      if (entry != null) {
        unawaited(_cache.saveCachedFile(entry.touch(_clock())));
      }
      return existing;
    }

    final Uri? uri = Uri.tryParse(videoUrl);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      return null;
    }

    final Future<File?>? pending = _inFlight[rastroId];
    if (pending != null) return pending;

    final Future<File?> job = _download(
      rastroId: rastroId,
      uri: uri,
      videoUrl: videoUrl,
      expiresAt: expiresAt,
    );
    _inFlight[rastroId] = job;
    try {
      return await job;
    } finally {
      _inFlight.remove(rastroId);
    }
  }

  /// Controlled prefetch: downloads at most [maxCount] uncached Rastros
  /// sequentially in the background without saturating bandwidth or memory.
  void prefetch(Iterable<Rastro> rastros, {int maxCount = 2}) {
    if (_disposed || _prefetching || maxCount <= 0) return;
    final List<Rastro> targets = <Rastro>[];
    for (final Rastro r in rastros) {
      if (targets.length >= maxCount) break;
      if (peekCachedFile(r.id, expectedUrl: r.videoUrl) != null) continue;
      final Uri? uri = Uri.tryParse(r.videoUrl);
      if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
        continue;
      }
      targets.add(r);
    }
    if (targets.isEmpty) return;

    _prefetching = true;
    unawaited(() async {
      try {
        for (final Rastro r in targets) {
          if (_disposed) break;
          await resolveVideoFile(
            rastroId: r.id,
            videoUrl: r.videoUrl,
            expiresAt: r.expiresAt,
          );
        }
      } finally {
        _prefetching = false;
      }
    }());
  }

  /// Removes a cached file from disk and Hive (e.g. when a Rastro is deleted).
  Future<void> evict(String rastroId) async {
    final CachedRastroFile? entry = _cache.cachedFile(rastroId);
    if (entry != null) {
      try {
        final File f = File(entry.localPath);
        if (await f.exists()) await f.delete();
      } on Object {
        // Best-effort cleanup.
      }
    }
    await _cache.removeCachedFile(rastroId);
  }

  Future<File?> _download({
    required String rastroId,
    required Uri uri,
    required String videoUrl,
    DateTime? expiresAt,
  }) async {
    try {
      if (!await _cacheDir.exists()) {
        await _cacheDir.create(recursive: true);
      }
      final String safeId = rastroId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final File partFile = File('${_cacheDir.path}/$safeId.part');
      final File finalFile = File('${_cacheDir.path}/$safeId.mp4');

      final HttpClientRequest req = await _http.getUrl(uri);
      final HttpClientResponse res = await req.close();
      if (res.statusCode < 200 || res.statusCode >= 300) {
        await res.drain<void>();
        return null;
      }

      final IOSink sink = partFile.openWrite();
      try {
        await res.pipe(sink);
      } catch (_) {
        try {
          await sink.close();
        } on Object {
          // Ignore close errors.
        }
        if (await partFile.exists()) await partFile.delete();
        return null;
      }

      if (await finalFile.exists()) {
        await finalFile.delete();
      }
      final File saved = await partFile.rename(finalFile.path);
      final int sizeBytes = await saved.length();
      final DateTime now = _clock();
      await _cache.saveCachedFile(
        CachedRastroFile(
          rastroId: rastroId,
          videoUrl: videoUrl,
          localPath: saved.path,
          sizeBytes: sizeBytes,
          cachedAt: now,
          lastAccessedAt: now,
          expiresAt: expiresAt,
        ),
      );
      unawaited(_pruneCache());
      return saved;
    } on Object {
      return null;
    }
  }

  Future<void> _pruneCache() async {
    final DateTime now = _clock();
    final List<CachedRastroFile> entries = _cache.allCachedFiles();
    final List<CachedRastroFile> active = <CachedRastroFile>[];

    for (final CachedRastroFile entry in entries) {
      final bool expired =
          entry.expiresAt != null && !entry.expiresAt!.isAfter(now);
      final bool missing = !File(entry.localPath).existsSync();
      if (expired || missing) {
        await evict(entry.rastroId);
      } else {
        active.add(entry);
      }
    }

    int totalBytes = active.fold<int>(
      0,
      (int sum, CachedRastroFile e) => sum + e.sizeBytes,
    );
    if (active.length <= maxCachedFiles && totalBytes <= maxCacheBytes) {
      return;
    }

    // Evict least-recently-used entries first.
    active.sort(
      (CachedRastroFile a, CachedRastroFile b) =>
          a.lastAccessedAt.compareTo(b.lastAccessedAt),
    );
    while (active.isNotEmpty &&
        (active.length > maxCachedFiles || totalBytes > maxCacheBytes)) {
      final CachedRastroFile oldest = active.removeAt(0);
      totalBytes -= oldest.sizeBytes;
      await evict(oldest.rastroId);
    }
  }

  void dispose() {
    _disposed = true;
    _http.close(force: true);
  }
}
