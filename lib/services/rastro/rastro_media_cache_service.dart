import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../../data/models/rastro.dart';
import '../../data/repositories/rastro_cache_repository.dart';
import 'rastro_download_queue.dart';
import 'rastro_performance_monitor.dart';
import 'rastro_preload_policy.dart';
import 'rastro_thumbnailer.dart';

/// One Rastro the pre-loader wants locally, with its download priority
/// (lower runs first).
@immutable
class RastroFetchTarget {
  const RastroFetchTarget(this.rastro, this.priority);

  final Rastro rastro;
  final int priority;
}

class _Outcome {
  const _Outcome(this.file, this.result);

  final File? file;
  final RastroDownloadResult result;
}

/// The single local cache for Rastro media, shared by the Feed and the viewer.
///
/// - Files (MP4 + first-frame JPEG) live on disk, one pair per Rastro id and
///   version; Hive only keeps the metadata.
/// - Every download goes through one [RastroDownloadQueue]: no duplicated
///   requests, bounded concurrency, priorities that can change at any moment.
/// - Disk use is bounded ([maxCacheBytes], 100 MB by default). Least recently
///   used entries go first; entries protected by the pre-loading window (the
///   playing one, the next ones and the last ones seen) are kept.
/// - Expired, deleted or no longer authorised Rastros are removed, and
///   [clearAll] wipes everything when the session ends.
class RastroMediaCacheService extends ChangeNotifier {
  RastroMediaCacheService({
    required RastroCacheRepository cache,
    Future<Directory> Function()? directoryProvider,
    HttpClient? httpClient,
    DateTime Function()? clock,
    this.maxCacheBytes = RastroPreloadPolicy.cacheBudgetBytes,
    RastroPerformanceMonitor? monitor,
    RastroNetworkMonitor? network,
    RastroDownloadQueue? queue,
    RastroThumbnailer? thumbnailer,
  }) : _cache = cache,
       _thumbnailer = thumbnailer,
       _directoryProvider = directoryProvider ?? _defaultDirectory,
       _http = httpClient ?? HttpClient(),
       _clock = clock ?? DateTime.now,
       monitor = monitor ?? RastroPerformanceMonitor(),
       network = network ?? RastroNetworkMonitor() {
    _http.connectionTimeout = const Duration(seconds: 10);
    this.queue =
        queue ?? RastroDownloadQueue(runner: _run, monitor: this.monitor);
    this.queue.addListener(notifyListeners);
  }

  final RastroCacheRepository _cache;
  final RastroThumbnailer? _thumbnailer;
  final Future<Directory> Function() _directoryProvider;
  final HttpClient _http;
  final DateTime Function() _clock;
  final int maxCacheBytes;
  final RastroPerformanceMonitor monitor;
  final RastroNetworkMonitor network;
  late final RastroDownloadQueue queue;

  final Map<String, Rastro> _known = <String, Rastro>{};
  Set<String> _protected = const <String>{};
  Future<Directory>? _dirFuture;
  bool _disposed = false;

  static Future<Directory> _defaultDirectory() async {
    try {
      final Directory base = await getApplicationSupportDirectory();
      return Directory('${base.path}/rastro_media');
    } on Object {
      return Directory('${Directory.systemTemp.path}/bruci_rastro_media');
    }
  }

  Future<Directory> _dir() => _dirFuture ??= () async {
    final Directory d = await _directoryProvider();
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }();

  // -- Reading ---------------------------------------------------------------

  CachedRastroFile? _entryFor(Rastro r) {
    final CachedRastroFile? e = _cache.cachedFile(r.id);
    if (e == null) return null;
    if (e.version != null && e.version != r.cacheVersion) return null;
    return e;
  }

  /// The local MP4, if it is already on disk (synchronous: usable in
  /// `build`/`initState` without awaiting anything).
  File? peekVideo(Rastro r) {
    final CachedRastroFile? e = _entryFor(r);
    if (e == null || e.localPath.isEmpty) return null;
    final File f = File(e.localPath);
    return f.existsSync() ? f : null;
  }

  /// The local first-frame JPEG, if it is already on disk.
  File? peekThumbnail(Rastro r) {
    final String? path = _entryFor(r)?.thumbnailPath;
    if (path == null || path.isEmpty) return null;
    final File f = File(path);
    return f.existsSync() ? f : null;
  }

  bool isFailed(String rastroId) => queue.isFailed(rastroId);

  bool isDownloading(String rastroId) => queue.isPending(rastroId);

  /// Records that [r] was just used, so least-recently-used eviction spares it.
  void markUsed(Rastro r) {
    final CachedRastroFile? e = _entryFor(r);
    if (e != null) unawaited(_cache.saveCachedFile(e.touch(_clock())));
  }

  // -- Fetching --------------------------------------------------------------

  /// Resolves the local MP4, downloading it (once) if needed. A cache hit
  /// returns at once and never touches the network.
  Future<File?> fetch(Rastro r, {int priority = 0}) async {
    if (_disposed) return null;
    final File? hit = peekVideo(r);
    monitor.recordCacheLookup(hit: hit != null);
    if (hit != null) {
      markUsed(r);
      return hit;
    }
    if (!_isHttp(r.videoUrl)) return null;
    _known[r.id] = r;
    final bool ok = await queue.request(r.id, priority: priority);
    return ok ? peekVideo(r) : null;
  }

  /// Applies the pre-loading plan: downloads what is missing in priority
  /// order, cancels downloads that lost relevance and updates which entries
  /// are protected from eviction.
  void applyPlan(
    List<RastroFetchTarget> targets, {
    required Set<String> protectedIds,
  }) {
    if (_disposed) return;
    _protected = protectedIds;
    final Map<String, int> priorities = <String, int>{};
    for (final RastroFetchTarget t in targets) {
      final Rastro r = t.rastro;
      if (!_isHttp(r.videoUrl)) continue;
      final bool hasVideo = peekVideo(r) != null;
      final bool needsThumb = r.hasThumbnail && peekThumbnail(r) == null;
      if (hasVideo && !needsThumb) {
        markUsed(r);
        continue;
      }
      _known[r.id] = r;
      priorities[r.id] = t.priority;
    }
    queue.applyPriorities(priorities);
    for (final MapEntry<String, int> e in priorities.entries) {
      unawaited(queue.request(e.key, priority: e.value));
    }
  }

  /// Manual retry (after the discreet "try again" message).
  Future<bool> retry(Rastro r) {
    _known[r.id] = r;
    return queue.retry(r.id);
  }

  Future<RastroDownloadResult> _run(String key, RastroCancelToken token) async {
    final Rastro? r = _known[key];
    if (r == null || _disposed) return RastroDownloadResult.cancelled;
    final Directory dir = await _dir();
    final String stem = '${_safe(r.id)}_${_safe(r.cacheVersion)}';

    // Thumbnail first: tiny, and it lets the UI show something at once.
    if (r.hasThumbnail && peekThumbnail(r) == null) {
      final _Outcome thumb = await _download(
        Uri.parse(r.thumbnailUrl!),
        File('${dir.path}/$stem.jpg'),
        token,
        reportSpeed: false,
      );
      if (token.isCancelled) return RastroDownloadResult.cancelled;
      if (thumb.file != null) await _store(r, thumbnail: thumb.file);
    }

    if (peekVideo(r) == null) {
      // The very same file already on disk under another Rastro id (same
      // storage path): copy it locally instead of downloading it again.
      final File? local = await _copyOfSameFile(r, dir, stem);
      if (local != null) await _store(r, video: local);
    }
    if (peekVideo(r) == null) {
      final _Outcome video = await _download(
        Uri.parse(r.videoUrl),
        File('${dir.path}/$stem.mp4'),
        token,
      );
      if (token.isCancelled) return RastroDownloadResult.cancelled;
      if (video.file == null) return video.result;
      await _store(r, video: video.file);
    }

    // Every Rastro gets a poster, also the ones published without a
    // thumbnail (older ones): taken from the file we now have locally.
    if (peekThumbnail(r) == null) {
      final File? video = peekVideo(r);
      final String? made = video == null
          ? null
          : await _thumbnailer?.thumbnailFor(video.path);
      if (made != null) {
        final File target = File('${dir.path}/$stem.jpg');
        try {
          if (await target.exists()) await target.delete();
          await _store(r, thumbnail: await File(made).rename(target.path));
        } on Object {
          // The poster is a nicety; never fail the Rastro because of it.
        }
      }
    }
    unawaited(_prune());
    return RastroDownloadResult.success;
  }

  Future<File?> _copyOfSameFile(Rastro r, Directory dir, String stem) async {
    for (final CachedRastroFile e in _cache.allCachedFiles()) {
      if (e.rastroId == r.id ||
          e.version != r.cacheVersion ||
          e.localPath.isEmpty) {
        continue;
      }
      final File source = File(e.localPath);
      if (!await source.exists()) continue;
      try {
        return await source.copy('${dir.path}/$stem.mp4');
      } on Object {
        return null;
      }
    }
    return null;
  }

  Future<_Outcome> _download(
    Uri uri,
    File target,
    RastroCancelToken token, {
    bool reportSpeed = true,
  }) async {
    final File part = File('${target.path}.part');
    final Stopwatch watch = Stopwatch()..start();
    try {
      final HttpClientRequest req = await _http.getUrl(uri);
      token.onCancel = () => req.abort();
      if (token.isCancelled) {
        req.abort();
        return const _Outcome(null, RastroDownloadResult.cancelled);
      }
      final HttpClientResponse res = await req.close();
      final int code = res.statusCode;
      if (code < 200 || code >= 300) {
        await res.drain<void>();
        // 4xx (except timeouts / rate limits) is a definitive answer about
        // this file, not a network problem: no retries, no network penalty.
        final bool definitive =
            code >= 400 && code < 500 && code != 408 && code != 429;
        if (definitive) {
          return const _Outcome(null, RastroDownloadResult.unavailable);
        }
        if (reportSpeed) network.recordFailure();
        return const _Outcome(null, RastroDownloadResult.failure);
      }
      final IOSink sink = part.openWrite();
      try {
        await sink.addStream(res.timeout(const Duration(seconds: 20)));
      } finally {
        await sink.close();
      }
      if (token.isCancelled) {
        await _deleteQuietly(part);
        return const _Outcome(null, RastroDownloadResult.cancelled);
      }
      if (await target.exists()) await target.delete();
      final File saved = await part.rename(target.path);
      final int bytes = await saved.length();
      monitor.bytesDownloaded += bytes;
      if (reportSpeed) {
        network.recordSuccess(bytes: bytes, elapsed: watch.elapsed);
      }
      return _Outcome(saved, RastroDownloadResult.success);
    } on Object {
      await _deleteQuietly(part);
      if (token.isCancelled) {
        return const _Outcome(null, RastroDownloadResult.cancelled);
      }
      if (reportSpeed) network.recordFailure();
      return const _Outcome(null, RastroDownloadResult.failure);
    } finally {
      token.onCancel = null;
    }
  }

  /// Registers the downloaded files in Hive (one entry per Rastro).
  Future<void> _store(Rastro r, {File? video, File? thumbnail}) async {
    final DateTime now = _clock();
    CachedRastroFile? e = _cache.cachedFile(r.id);
    if (e != null && e.version != null && e.version != r.cacheVersion) {
      await evict(r.id);
      e = null;
    }
    e ??= CachedRastroFile(
      rastroId: r.id,
      videoUrl: r.videoUrl,
      localPath: '',
      sizeBytes: 0,
      cachedAt: now,
      lastAccessedAt: now,
      expiresAt: r.expiresAt,
      circleId: r.circleId.isEmpty ? null : r.circleId,
      version: r.cacheVersion,
    );
    e = e.copyWith(
      localPath: video?.path,
      sizeBytes: video == null ? null : await video.length(),
      thumbnailPath: thumbnail?.path,
      thumbnailBytes: thumbnail == null ? null : await thumbnail.length(),
      lastAccessedAt: now,
    );
    await _cache.saveCachedFile(e);
    notifyListeners();
  }

  /// Puts a just-published Rastro straight into the cache, so its author never
  /// downloads their own video back.
  Future<void> seedLocal(
    Rastro r, {
    required Uint8List videoBytes,
    Uint8List? thumbnailBytes,
  }) async {
    if (_disposed) return;
    try {
      final Directory dir = await _dir();
      final String stem = '${_safe(r.id)}_${_safe(r.cacheVersion)}';
      final File video = await File('${dir.path}/$stem.mp4')
          .writeAsBytes(videoBytes, flush: true);
      File? thumb;
      if (thumbnailBytes != null && thumbnailBytes.isNotEmpty) {
        thumb = await File('${dir.path}/$stem.jpg')
            .writeAsBytes(thumbnailBytes, flush: true);
      }
      await _store(r, video: video, thumbnail: thumb);
      unawaited(_prune());
    } on Object {
      // Best effort: the viewer simply downloads it if seeding failed.
    }
  }

  // -- Eviction --------------------------------------------------------------

  /// Removes one Rastro's files and metadata (deleted, expired, revoked).
  Future<void> evict(String rastroId) async {
    final CachedRastroFile? e = _cache.cachedFile(rastroId);
    if (e != null) {
      if (e.localPath.isNotEmpty) await _deleteQuietly(File(e.localPath));
      if (e.thumbnailPath != null) {
        await _deleteQuietly(File(e.thumbnailPath!));
      }
    }
    await _cache.removeCachedFile(rastroId);
  }

  /// Drops cached Rastros of [circleId] that are no longer in [liveIds]
  /// (expired or deleted by their author).
  Future<void> reconcile(String circleId, Set<String> liveIds) async {
    for (final CachedRastroFile e in _cache.allCachedFiles()) {
      if (e.circleId == circleId && !liveIds.contains(e.rastroId)) {
        await evict(e.rastroId);
      }
    }
  }

  /// Drops cached Rastros of groups the user can no longer access.
  Future<void> retainCircles(Set<String> circleIds) async {
    for (final CachedRastroFile e in _cache.allCachedFiles()) {
      final String? c = e.circleId;
      if (c != null && !circleIds.contains(c)) await evict(e.rastroId);
    }
  }

  /// Removes expired entries, files that vanished and, when over budget, the
  /// least recently used unprotected entries.
  Future<void> prune() => _prune();

  Future<void> _prune() async {
    final DateTime now = _clock();
    final List<CachedRastroFile> active = <CachedRastroFile>[];
    for (final CachedRastroFile e in _cache.allCachedFiles()) {
      final bool expired = e.expiresAt != null && !e.expiresAt!.isAfter(now);
      final bool missing =
          e.localPath.isNotEmpty && !File(e.localPath).existsSync();
      if (expired || missing) {
        await evict(e.rastroId);
      } else {
        active.add(e);
      }
    }
    int total = active.fold<int>(
      0,
      (int s, CachedRastroFile e) => s + e.totalBytes,
    );
    if (total <= maxCacheBytes) return;
    active.sort(
      (CachedRastroFile a, CachedRastroFile b) =>
          a.lastAccessedAt.compareTo(b.lastAccessedAt),
    );
    for (final CachedRastroFile e in active) {
      if (total <= maxCacheBytes) break;
      if (_protected.contains(e.rastroId)) continue;
      total -= e.totalBytes;
      await evict(e.rastroId);
    }
  }

  /// Total bytes on disk tracked by the cache.
  int get totalBytes => _cache.allCachedFiles().fold<int>(
    0,
    (int s, CachedRastroFile e) => s + e.totalBytes,
  );

  /// Ends the session: cancels downloads and wipes every private file and
  /// record (the media directory is deleted as a whole, orphans included).
  Future<void> clearAll() async {
    queue.cancelAll();
    _known.clear();
    _protected = const <String>{};
    try {
      final Directory d = await _dir();
      if (await d.exists()) await d.delete(recursive: true);
      _dirFuture = null;
    } on Object {
      // Nothing else to do; metadata is wiped below anyway.
    }
    await _cache.clear();
    notifyListeners();
  }

  /// Startup sweep: files on disk that Hive does not know about are removed.
  Future<void> sweepOrphans() async {
    try {
      final Directory d = await _dir();
      final Set<String> known = <String>{
        for (final CachedRastroFile e in _cache.allCachedFiles()) ...<String>[
          if (e.localPath.isNotEmpty) e.localPath,
          if (e.thumbnailPath != null) e.thumbnailPath!,
        ],
      };
      await for (final FileSystemEntity f in d.list()) {
        if (f is File && !known.contains(f.path)) await _deleteQuietly(f);
      }
    } on Object {
      // Best effort.
    }
  }

  static bool _isHttp(String url) {
    final Uri? uri = Uri.tryParse(url);
    return uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
  }

  static String _safe(String v) => v.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');

  static Future<void> _deleteQuietly(File f) async {
    try {
      if (await f.exists()) await f.delete();
    } on Object {
      // Best effort.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    queue.removeListener(notifyListeners);
    queue.dispose();
    _http.close(force: true);
    super.dispose();
  }
}
