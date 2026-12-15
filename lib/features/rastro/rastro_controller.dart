import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/utils/geo.dart';
import '../../data/firebase/firestore_paths.dart';
import '../../data/models/app_user.dart';
import '../../data/models/circle.dart';
import '../../data/models/circle_event.dart';
import '../../data/models/rastro.dart';
import '../../data/repositories/event_repository.dart';
import '../../data/repositories/rastro_cache_repository.dart';
import '../../data/repositories/rastro_repository.dart';
import '../../domain/rastro/rastro_rules.dart';
import '../../services/rastro/rastro_media_cache_service.dart';
import '../../services/rastro/rastro_preload_coordinator.dart';
import '../circles/circle_controller.dart';

class RastroController extends ChangeNotifier {
  RastroController({
    required CircleController circles,
    required RastroRepository repository,
    RastroCacheRepository? cache,
    RastroMediaCacheService? mediaCache,
    RastroPreloadCoordinator? preload,
    EventRepository? events,
    DateTime Function()? clock,
  }) : _circles = circles,
       _repo = repository,
       _cache = cache,
       _mediaCache = mediaCache,
       _preload = preload,
       _events = events,
       _clock = clock ?? DateTime.now {
    if (_cache != null) {
      _seenIds.addAll(_cache.seenIds());
      final String? circleId = _circles.activeCircle?.id;
      if (circleId != null) {
        final List<Rastro> cached = _cache.cachedRastros(circleId);
        if (cached.isNotEmpty) _raw = cached;
      }
    }
    _circles.addListener(_onCirclesChanged);
  }

  final CircleController _circles;
  final RastroRepository _repo;
  final RastroCacheRepository? _cache;
  final RastroMediaCacheService? _mediaCache;
  final RastroPreloadCoordinator? _preload;
  final EventRepository? _events;
  final DateTime Function() _clock;

  StreamSubscription<List<Rastro>>? _sub;
  String? _subscribedCircleId;
  String? _lastUid;
  List<Rastro> _raw = const <Rastro>[];
  final Set<String> _seenIds = <String>{};
  bool _started = false;
  bool _uploading = false;
  bool _deleting = false;
  bool _disposed = false;

  bool get uploading => _uploading;
  bool get deleting => _deleting;
  String? get currentUid => _circles.uid;
  AppUser? get currentUser => _circles.user;
  Set<String> get seenIds => Set<String>.unmodifiable(_seenIds);

  List<Rastro> get activeRastros {
    final DateTime now = _clock();
    return _raw.where((Rastro r) => RastroRules.isActive(r, now)).toList();
  }

  List<Rastro> get ownRastros {
    final String? uid = _circles.uid;
    if (uid == null) return const <Rastro>[];
    final List<Rastro> mine =
        activeRastros.where((Rastro r) => r.authorUid == uid).toList()
          ..sort((Rastro a, Rastro b) => a.createdAt.compareTo(b.createdAt));
    return mine;
  }

  bool get hasOwnActiveRastro => ownRastros.isNotEmpty;

  bool get hasUnseenOwnRastro =>
      ownRastros.any((Rastro r) => !_seenIds.contains(r.id));

  List<RastroAuthorGroup> get otherAuthorGroups => RastroRules.groupByAuthor(
    _raw,
    seenIds: _seenIds,
    now: _clock(),
    excludeUid: _circles.uid,
  );

  List<RastroAuthorGroup> get allAuthorGroups {
    final List<RastroAuthorGroup> groups = <RastroAuthorGroup>[];
    final List<Rastro> mine = ownRastros;
    if (mine.isNotEmpty) {
      final Rastro latest = mine.last;
      groups.add(
        RastroAuthorGroup(
          authorUid: latest.authorUid,
          authorName: latest.authorName,
          authorFirstName: latest.authorFirstName,
          authorInitials: latest.authorInitials,
          authorPhotoUrl: latest.authorPhotoUrl,
          rastros: List<Rastro>.unmodifiable(mine),
          hasUnseen: mine.any((Rastro r) => !_seenIds.contains(r.id)),
        ),
      );
    }
    groups.addAll(otherAuthorGroups);
    return groups;
  }

  Rastro? findById(String rastroId) {
    for (final Rastro r in activeRastros) {
      if (r.id == rastroId) return r;
    }
    return null;
  }

  void markSeen(String rastroId) {
    if (_seenIds.add(rastroId)) {
      unawaited(_cache?.markSeen(rastroId));
      _syncPreload();
      _notify();
    }
  }

  Future<Rastro> publishVideo({
    required Uint8List bytes,
    required Duration duration,
    Uint8List? thumbnailBytes,
    String? circleId,
    String? caption,
    String? placeName,
    String? address,
    GeoCoordinate? coordinate,
    int width = RastroRules.outputWidth,
    int height = RastroRules.outputHeight,
    int fps = RastroRules.outputFps,
    int? bitrateBps,
    bool createFeedEvent = true,
  }) async {
    final String? targetCircleId = circleId ?? _circles.activeCircle?.id;
    final AppUser? user = _circles.user;
    if (targetCircleId == null || user == null) {
      throw StateError('No active group or signed-in user.');
    }
    final RastroDurationStatus status = RastroRules.validateDuration(duration);
    if (status != RastroDurationStatus.valid) {
      throw ArgumentError.value(
        duration,
        'duration',
        'Rastro duration must be 3 seconds ($status).',
      );
    }
    if (bytes.isEmpty || bytes.length > RastroRules.maxFileSizeBytes) {
      throw ArgumentError.value(
        bytes.length,
        'bytes',
        'Rastro video exceeds the ${RastroRules.maxFileSizeBytes} byte compressed limit.',
      );
    }

    _uploading = true;
    _notify();
    try {
      final String id = _repo.newRastroId(targetCircleId);
      final String storagePath = FirestorePaths.rastroVideo(
        targetCircleId,
        user.uid,
        id,
      );
      final String videoUrl = await _repo.uploadVideo(
        storagePath: storagePath,
        bytes: bytes,
      );
      // Upload da miniatura é melhor-esforço; o Rastro continua válido sem ela.
      String? thumbnailUrl;
      String? thumbnailPath;
      if (thumbnailBytes != null && thumbnailBytes.isNotEmpty) {
        final String path = FirestorePaths.rastroThumbnail(
          targetCircleId,
          user.uid,
          id,
        );
        try {
          thumbnailUrl = await _repo.uploadThumbnail(
            storagePath: path,
            bytes: thumbnailBytes,
          );
          thumbnailPath = path;
        } on Object {
          thumbnailUrl = null;
        }
      }
      final DateTime createdAt = _clock();
      final String? normalizedCaption =
          caption != null && caption.trim().isNotEmpty ? caption.trim() : null;
      final Rastro rastro = Rastro(
        id: id,
        circleId: targetCircleId,
        authorUid: user.uid,
        authorName: user.fullName,
        authorPhotoUrl: user.photoUrl,
        videoUrl: videoUrl,
        storagePath: storagePath,
        durationMs: duration.inMilliseconds,
        createdAt: createdAt,
        expiresAt: RastroRules.computeExpiresAt(createdAt),
        caption: normalizedCaption,
        placeName: placeName,
        address: address,
        coordinate: coordinate,
        width: width,
        height: height,
        fps: fps,
        bitrateBps: bitrateBps,
        sizeBytes: bytes.length,
        thumbnailUrl: thumbnailUrl,
        thumbnailPath: thumbnailPath,
      );
      await _repo.addRastro(rastro);
      // Popula o cache local do autor para evitar re-download dos arquivos recém-enviados.
      unawaited(
        _mediaCache?.seedLocal(
          rastro,
          videoBytes: bytes,
          thumbnailBytes: thumbnailUrl == null ? null : thumbnailBytes,
        ),
      );

      // Reutiliza o mesmo arquivo do Storage no evento de check-in sem duplicar upload.
      if (createFeedEvent && coordinate != null && _events != null) {
        final Circle? targetCircle = _circles.circles
            .where((Circle c) => c.id == targetCircleId)
            .firstOrNull;
        try {
          await _events.addEvent(
            CircleEvent(
              id: 'rastro-checkin-$id',
              circleId: targetCircleId,
              type: CircleEventType.checkIn,
              actorUid: user.uid,
              actorName: user.fullName,
              actorPhotoUrl: user.photoUrl,
              createdAt: createdAt,
              groupName: targetCircle?.name,
              groupNames: targetCircle == null
                  ? const <String>[]
                  : <String>[targetCircle.name],
              message: normalizedCaption,
              placeName: placeName,
              address: address,
              coordinate: coordinate,
              rastroId: id,
              rastroVideoUrl: videoUrl,
              rastroThumbnailUrl: thumbnailUrl,
            ),
          );
        } on Object {
          // O Rastro já foi publicado; o evento no feed é melhor-esforço.
        }
      }

      return rastro;
    } finally {
      _uploading = false;
      _notify();
    }
  }

  Future<void> deleteRastro(Rastro rastro) async {
    if (rastro.authorUid != _circles.uid) return;
    _deleting = true;
    _notify();
    try {
      await _repo.deleteRastro(rastro);
      await _mediaCache?.evict(rastro.id);
    } finally {
      _deleting = false;
      _notify();
    }
  }

  void start() {
    if (_started) return;
    _started = true;
    _onCirclesChanged();
  }

  void _onCirclesChanged() {
    if (!_started) return;
    // Sessão encerrada: limpa arquivos e registros privados locais.
    final String? uid = _circles.uid;
    if (_lastUid != null && uid == null) {
      unawaited(_mediaCache?.clearAll());
      _preload?.updateFeed(const <Rastro>[]);
      _seenIds.clear();
      _raw = const <Rastro>[];
    }
    _lastUid = uid;
    // Remove mídia em cache de grupos aos quais o usuário não pertence mais.
    if (uid != null && _circles.circles.isNotEmpty) {
      unawaited(
        _mediaCache?.retainCircles(
          _circles.circles.map((Circle c) => c.id).toSet(),
        ),
      );
    }
    final String? circleId = _circles.activeCircle?.id;
    if (circleId == _subscribedCircleId) return;
    _subscribedCircleId = circleId;
    _sub?.cancel();
    _sub = null;
    if (circleId == null) {
      if (_raw.isNotEmpty) {
        _raw = const <Rastro>[];
        _notify();
      }
      return;
    }

    final List<Rastro> cached =
        _cache?.cachedRastros(circleId) ?? const <Rastro>[];
    if (cached.isNotEmpty) {
      _raw = cached;
      _syncPreload();
      _notify();
    }

    _sub = _repo
        .watchRastros(circleId, _clock())
        .listen(
          (List<Rastro> items) {
            _raw = items;
            unawaited(_cache?.saveRastros(circleId, items));
            unawaited(
              _mediaCache?.reconcile(
                circleId,
                items.map((Rastro r) => r.id).toSet(),
              ),
            );
            _syncPreload();
            _notify();
          },
          onError: (_) {
            // Mantém os últimos itens conhecidos em falhas transitórias de rede.
          },
        );
  }

  void _syncPreload() {
    final RastroPreloadCoordinator? preload = _preload;
    if (preload == null) return;
    final List<RastroAuthorGroup> groups = allAuthorGroups;
    final List<Rastro> playlist = <Rastro>[
      for (final RastroAuthorGroup g in groups) ...g.rastros,
    ];
    int focus = 0;
    final Set<String> visible = <String>{};
    int offset = 0;
    bool focusSet = false;
    for (int gi = 0; gi < groups.length; gi++) {
      final RastroAuthorGroup g = groups[gi];
      final int firstUnseen = g.rastros.indexWhere(
        (Rastro r) => !_seenIds.contains(r.id),
      );
      final int pick = firstUnseen >= 0 ? firstUnseen : 0;
      if (gi < _visibleAvatars) visible.add(g.rastros[pick].id);
      if (!focusSet && g.hasUnseen) {
        focus = offset + pick;
        focusSet = true;
      }
      offset += g.rastros.length;
    }
    preload.updateFeed(playlist, focusIndex: focus, visibleIds: visible);
  }

  static const int _visibleAvatars = 6;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _circles.removeListener(_onCirclesChanged);
    _sub?.cancel();
    super.dispose();
  }
}
