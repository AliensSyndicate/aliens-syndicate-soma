import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/firebase/firestore_paths.dart';
import '../../data/models/app_user.dart';
import '../../data/models/rastro.dart';
import '../../data/repositories/rastro_repository.dart';
import '../../domain/rastro/rastro_rules.dart';
import '../circles/circle_controller.dart';

/// Manages ephemeral 24-hour Rastros for the active group: streaming, seen
/// state, publishing (3–5 s silent video), and immediate manual deletion.
class RastroController extends ChangeNotifier {
  RastroController({
    required CircleController circles,
    required RastroRepository repository,
    DateTime Function()? clock,
  }) : _circles = circles,
       _repo = repository,
       _clock = clock ?? DateTime.now {
    _circles.addListener(_onCirclesChanged);
    _onCirclesChanged();
  }

  final CircleController _circles;
  final RastroRepository _repo;
  final DateTime Function() _clock;

  StreamSubscription<List<Rastro>>? _sub;
  String? _subscribedCircleId;
  List<Rastro> _raw = const <Rastro>[];
  final Set<String> _seenIds = <String>{};
  bool _uploading = false;
  bool _deleting = false;
  bool _disposed = false;

  bool get uploading => _uploading;
  bool get deleting => _deleting;
  String? get currentUid => _circles.uid;
  AppUser? get currentUser => _circles.user;
  Set<String> get seenIds => Set<String>.unmodifiable(_seenIds);

  /// All non-expired Rastros in the active group.
  List<Rastro> get activeRastros {
    final DateTime now = _clock();
    return _raw.where((Rastro r) => RastroRules.isActive(r, now)).toList();
  }

  /// Active Rastros published by the signed-in user (oldest first).
  List<Rastro> get ownRastros {
    final String? uid = _circles.uid;
    if (uid == null) return const <Rastro>[];
    final List<Rastro> mine = activeRastros
        .where((Rastro r) => r.authorUid == uid)
        .toList()
      ..sort((Rastro a, Rastro b) => a.createdAt.compareTo(b.createdAt));
    return mine;
  }

  bool get hasOwnActiveRastro => ownRastros.isNotEmpty;

  bool get hasUnseenOwnRastro =>
      ownRastros.any((Rastro r) => !_seenIds.contains(r.id));

  /// Other group members with active Rastros, grouped for the Stories strip.
  List<RastroAuthorGroup> get otherAuthorGroups => RastroRules.groupByAuthor(
    _raw,
    seenIds: _seenIds,
    now: _clock(),
    excludeUid: _circles.uid,
  );

  /// All authors (own first when present, then others) for building the Reels
  /// vertical playlist.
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

  void markSeen(String rastroId) {
    if (_seenIds.add(rastroId)) {
      _notify();
    }
  }

  /// Validates the 3–5 s duration and file size cap, uploads the silent video
  /// to Firebase Storage, and publishes the 24-hour Rastro document.
  Future<Rastro> publishVideo({
    required Uint8List bytes,
    required Duration duration,
    String? placeName,
  }) async {
    final String? circleId = _circles.activeCircle?.id;
    final AppUser? user = _circles.user;
    if (circleId == null || user == null) {
      throw StateError('No active group or signed-in user.');
    }
    final RastroDurationStatus status = RastroRules.validateDuration(duration);
    if (status != RastroDurationStatus.valid) {
      throw ArgumentError.value(
        duration,
        'duration',
        'Rastro duration must be between 3 and 5 seconds ($status).',
      );
    }
    if (bytes.isEmpty || bytes.length > RastroRules.maxFileSizeBytes) {
      throw ArgumentError.value(
        bytes.length,
        'bytes',
        'Rastro video exceeds the ${RastroRules.maxFileSizeBytes} byte limit.',
      );
    }

    _uploading = true;
    _notify();
    try {
      final String id = _repo.newRastroId(circleId);
      final String storagePath = FirestorePaths.rastroVideo(
        circleId,
        user.uid,
        id,
      );
      final String videoUrl = await _repo.uploadVideo(
        storagePath: storagePath,
        bytes: bytes,
      );
      final DateTime createdAt = _clock();
      final Rastro rastro = Rastro(
        id: id,
        circleId: circleId,
        authorUid: user.uid,
        authorName: user.fullName,
        authorPhotoUrl: user.photoUrl,
        videoUrl: videoUrl,
        storagePath: storagePath,
        durationMs: duration.inMilliseconds,
        createdAt: createdAt,
        expiresAt: RastroRules.computeExpiresAt(createdAt),
        placeName: placeName,
      );
      await _repo.addRastro(rastro);
      return rastro;
    } finally {
      _uploading = false;
      _notify();
    }
  }

  /// Immediately deletes a Rastro (Firestore doc + Storage video). Only the
  /// author can delete their own Rastro.
  Future<void> deleteRastro(Rastro rastro) async {
    if (rastro.authorUid != _circles.uid) return;
    _deleting = true;
    _notify();
    try {
      await _repo.deleteRastro(rastro);
    } finally {
      _deleting = false;
      _notify();
    }
  }

  void _onCirclesChanged() {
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
    _sub = _repo
        .watchRastros(circleId, _clock())
        .listen(
          (List<Rastro> items) {
            _raw = items;
            _notify();
          },
          onError: (_) {
            // Keep last known items on transient network errors.
          },
        );
  }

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
