import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../core/utils/geo.dart';
import '../../data/models/app_user.dart';
import '../../data/models/circle.dart';
import '../../data/models/circle_event.dart';
import '../../data/models/nearby_place.dart';
import '../../data/models/place.dart';
import '../../data/models/rastro.dart';
import '../../data/repositories/event_repository.dart';
import '../../services/geocoding/geocoding_service.dart';
import '../../services/location/location_source.dart';
import '../../services/location/location_tracker.dart';
import '../../services/places/nearby_places_service.dart';
import '../../services/rastro/rastro_video_compressor.dart';
import '../circles/circle_controller.dart';
import '../rastro/rastro_controller.dart';

enum CheckInSheetStatus {
  loading,
  ready,
  locationError,
  saving,
  success,
  error,
}

/// Dados imutáveis necessários para publicar um Check-in em segundo plano após fechar o modal.
class CheckInSubmission {
  const CheckInSubmission({
    required this.place,
    required this.circleIds,
    this.currentAddress,
    this.comment,
    this.rastroVideo,
  });

  final NearbyPlace place;
  final Set<String> circleIds;
  final String? currentAddress;
  final String? comment;
  final CompressedRastroVideo? rastroVideo;
}

/// Controlador do modal de criação de Check-in (adaptado do CheckinController do Passport Flutter).
class CheckInController extends ChangeNotifier {
  CheckInController({
    required CircleController circles,
    required LocationTracker tracker,
    required LocationSource locationSource,
    required GeocodingService geocoding,
    required NearbyPlacesService nearbyPlaces,
    required EventRepository events,
    required RastroController rastros,
    this.language = 'pt',
    DateTime Function()? clock,
  }) : _circles = circles,
       _tracker = tracker,
       _locationSource = locationSource,
       _geocoding = geocoding,
       _nearbyPlaces = nearbyPlaces,
       _events = events,
       _rastros = rastros,
       _clock = clock ?? DateTime.now {
    final String? activeId = _circles.activeCircle?.id;
    if (activeId != null) {
      _selectedCircleIds.add(activeId);
    } else if (_circles.circles.isNotEmpty) {
      _selectedCircleIds.add(_circles.circles.first.id);
    }
  }

  final CircleController _circles;
  final LocationTracker _tracker;
  final LocationSource _locationSource;
  final GeocodingService _geocoding;
  final NearbyPlacesService _nearbyPlaces;
  final EventRepository _events;
  final RastroController _rastros;
  final String language;
  final DateTime Function() _clock;

  bool _disposed = false;
  bool _published = false;
  Timer? _searchDebounce;

  CheckInSheetStatus _status = CheckInSheetStatus.loading;
  GeoCoordinate? _currentCoordinate;
  String? _currentAddress;
  List<NearbyPlace> _nearby = const <NearbyPlace>[];
  List<NearbyPlace> _remoteResults = const <NearbyPlace>[];
  bool _searching = false;
  String _query = '';
  NearbyPlace? _selectedPlace;
  String _comment = '';
  CompressedRastroVideo? _rastroVideo;
  final Set<String> _selectedCircleIds = <String>{};
  Object? _error;

  CheckInSheetStatus get status => _status;
  bool get isSaving => _status == CheckInSheetStatus.saving;
  bool get isSearching => _searching;
  GeoCoordinate? get currentCoordinate => _currentCoordinate;
  String? get currentAddress => _currentAddress;
  String get query => _query;
  NearbyPlace? get selectedPlace => _selectedPlace;
  String get comment => _comment;
  CompressedRastroVideo? get rastroVideo => _rastroVideo;
  Set<String> get selectedCircleIds => Set<String>.unmodifiable(_selectedCircleIds);
  List<Circle> get availableCircles => _circles.circles;
  Object? get error => _error;

  bool get canPublish =>
      !isSaving &&
      !_published &&
      _selectedPlace != null &&
      _selectedPlace!.name.trim().isNotEmpty &&
      _selectedCircleIds.isNotEmpty;

  List<NearbyPlace> get visibleSuggestions {
    final String trimmed = _query.trim().toLowerCase();
    if (trimmed.isEmpty) return _nearby;
    final List<NearbyPlace> localMatches = _nearby
        .where(
          (NearbyPlace p) =>
              p.name.toLowerCase().contains(trimmed) ||
              (p.address?.toLowerCase().contains(trimmed) ?? false) ||
              (p.category?.toLowerCase().contains(trimmed) ?? false),
        )
        .toList();
    if (_remoteResults.isEmpty) return localMatches;
    final Set<String> seen = localMatches
        .map((NearbyPlace p) => p.name.toLowerCase())
        .toSet();
    return <NearbyPlace>[
      ...localMatches,
      for (final NearbyPlace p in _remoteResults)
        if (seen.add(p.name.toLowerCase())) p,
    ];
  }

  Future<void> initialize({bool forceRefresh = false}) async {
    if (_disposed) return;
    _status = CheckInSheetStatus.loading;
    _error = null;
    _notify();

    try {
      final GeoCoordinate? coord = await _resolveCurrentCoordinate();
      if (_disposed) return;
      if (coord == null) {
        _status = CheckInSheetStatus.locationError;
        _notify();
        return;
      }
      _currentCoordinate = coord;

      final Future<String?> addressFuture = _geocoding
          .addressFor(coord)
          .catchError((_) => null);
      final Future<List<NearbyPlace>> nearbyFuture = _nearbyPlaces
          .fetchNearby(
            coord,
            language: language,
            forceRefresh: forceRefresh,
          )
          .catchError((_) => const <NearbyPlace>[]);

      final String? address = await addressFuture;
      final List<NearbyPlace> remoteNearby = await nearbyFuture;
      if (_disposed) return;

      _currentAddress = address ?? _tracker.lastAddress;
      final List<NearbyPlace> suggestions = _mergeSuggestions(
        coord: coord,
        address: _currentAddress,
        remote: remoteNearby,
      );
      _nearby = suggestions;
      _selectedPlace ??= suggestions.isNotEmpty
          ? suggestions.first
          : NearbyPlace(
              id: 'current-location',
              name: _currentAddress ?? _formatCoordinate(coord),
              coordinate: coord,
              distanceMeters: 0,
              address: _currentAddress,
            );
      _status = CheckInSheetStatus.ready;
      _notify();
    } on Object catch (e) {
      if (_disposed) return;
      _error = e;
      _status = CheckInSheetStatus.locationError;
      _notify();
    }
  }

  Future<GeoCoordinate?> _resolveCurrentCoordinate() async {
    try {
      final LocationFix? fresh = await _locationSource.currentFix().timeout(
        const Duration(seconds: 6),
        onTimeout: () => null,
      );
      if (fresh != null) return fresh.coordinate;
    } on Object {
      // Cai para as últimas coordenadas conhecidas se o GPS imediato falhar.
    }
    if (_tracker.lastFix != null) return _tracker.lastFix!.coordinate;
    if (_circles.me?.location != null) return _circles.me!.location!.coordinate;
    final String? activeId = _circles.activeCircle?.id;
    if (activeId != null) {
      return _circles.lastOwnLocationIn(activeId)?.coordinate;
    }
    return null;
  }

  List<NearbyPlace> _mergeSuggestions({
    required GeoCoordinate coord,
    required String? address,
    required List<NearbyPlace> remote,
  }) {
    final List<NearbyPlace> merged = <NearbyPlace>[];
    final Set<String> seen = <String>{};

    // Inclui lugares cadastrados próximos como sugestões de nome sem acionar geofencing.
    for (final Place saved in _circles.places) {
      final double dist = coord.distanceTo(saved.center);
      if (dist <= 500 && seen.add(saved.name.toLowerCase())) {
        merged.add(
          NearbyPlace(
            id: 'saved-${saved.id}',
            name: saved.name,
            category: saved.category.name,
            coordinate: saved.center,
            distanceMeters: dist,
            address: saved.address,
          ),
        );
      }
    }

    for (final NearbyPlace p in remote) {
      if (seen.add(p.name.toLowerCase())) {
        merged.add(p);
      }
    }

    if (address != null &&
        address.trim().isNotEmpty &&
        seen.add(address.trim().toLowerCase())) {
      merged.add(
        NearbyPlace(
          id: 'current-address',
          name: address.trim(),
          coordinate: coord,
          distanceMeters: 0,
          address: address.trim(),
        ),
      );
    }

    merged.sort(
      (NearbyPlace a, NearbyPlace b) =>
          (a.distanceMeters ?? double.infinity).compareTo(
            b.distanceMeters ?? double.infinity,
          ),
    );
    return merged;
  }

  void setQuery(String value) {
    if (_query == value) return;
    _query = value;
    _searchDebounce?.cancel();
    final String trimmed = value.trim();
    if (trimmed.length < 2) {
      _remoteResults = const <NearbyPlace>[];
      _searching = false;
      _notify();
      return;
    }
    _searching = true;
    _notify();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () async {
      try {
        final List<NearbyPlace> found = await _nearbyPlaces.searchPlaces(
          trimmed,
          near: _currentCoordinate,
          language: language,
        );
        if (_disposed || _query.trim() != trimmed) return;
        _remoteResults = found;
      } on Object {
        if (_disposed) return;
        _remoteResults = const <NearbyPlace>[];
      } finally {
        if (!_disposed && _query.trim() == trimmed) {
          _searching = false;
          _notify();
        }
      }
    });
  }

  void selectPlace(NearbyPlace place) {
    _selectedPlace = place;
    _notify();
  }

  /// Define um nome personalizado preservando sempre as coordenadas geográficas reais atuais.
  void setCustomPlaceName(String rawName) {
    final String name = rawName.trim();
    final GeoCoordinate? coord = _currentCoordinate;
    if (name.isEmpty || coord == null) return;
    _selectedPlace = NearbyPlace(
      id: 'custom-location',
      name: name,
      coordinate: coord,
      distanceMeters: 0,
      address: _currentAddress,
      isCustom: true,
    );
    _notify();
  }

  void setComment(String value) {
    _comment = value;
  }

  void setRastro(CompressedRastroVideo? video) {
    _rastroVideo = video;
    _notify();
  }

  void clearMedia() {
    _rastroVideo = null;
    _notify();
  }

  void toggleCircle(String circleId) {
    if (_selectedCircleIds.contains(circleId)) {
      if (_selectedCircleIds.length > 1) {
        _selectedCircleIds.remove(circleId);
        _notify();
      }
    } else {
      _selectedCircleIds.add(circleId);
      _notify();
    }
  }

  /// Prepara os dados para publicação em segundo plano e bloqueia envios duplicados.
  CheckInSubmission? takeSubmission() {
    if (!canPublish) return null;
    final NearbyPlace? place = _selectedPlace;
    if (place == null) return null;
    _published = true;
    final CompressedRastroVideo? rastro = _rastroVideo;
    _rastroVideo = null;
    return CheckInSubmission(
      place: place,
      circleIds: Set<String>.of(_selectedCircleIds),
      currentAddress: _currentAddress,
      comment: _comment.trim().isEmpty ? null : _comment.trim(),
      rastroVideo: rastro,
    );
  }

  /// Executa a publicação de um [CheckInSubmission] de forma independente do ciclo de vida do modal.
  static Future<CircleEvent?> publishSubmission(
    CheckInSubmission submission, {
    required CircleController circles,
    required EventRepository events,
    required RastroController rastros,
    DateTime Function()? clock,
  }) async {
    final AppUser? user = circles.user;
    if (user == null) return null;
    final List<Circle> targetCircles = circles.circles
        .where((Circle c) => submission.circleIds.contains(c.id))
        .toList();
    if (targetCircles.isEmpty) return null;

    final DateTime createdAt = (clock ?? DateTime.now)();
    final List<String> groupNames = targetCircles
        .map((Circle c) => c.name)
        .toList();

    Uint8List? rastroBytes;
    Uint8List? rastroThumbBytes;
    final CompressedRastroVideo? rastroVideo = submission.rastroVideo;
    try {
      if (rastroVideo != null) {
        rastroBytes = await File(rastroVideo.outputPath).readAsBytes();
        if (rastroVideo.thumbnailPath != null) {
          final File thumbFile = File(rastroVideo.thumbnailPath!);
          if (await thumbFile.exists()) {
            rastroThumbBytes = await thumbFile.readAsBytes();
          }
        }
      }

      CircleEvent? primaryEvent;
      final String? activeId = circles.activeCircle?.id;

      for (final Circle circle in targetCircles) {
        final String eventId = events.newEventId(circle.id);
        String? rastroId;
        String? rastroVideoUrl;
        String? rastroThumbnailUrl;

        if (rastroVideo != null && rastroBytes != null) {
          final Rastro publishedRastro = await rastros.publishVideo(
            bytes: rastroBytes,
            thumbnailBytes: rastroThumbBytes,
            duration: rastroVideo.duration,
            circleId: circle.id,
            placeName: submission.place.name,
            address: submission.place.address ?? submission.currentAddress,
            coordinate: submission.place.coordinate,
            caption: submission.comment,
            width: rastroVideo.width,
            height: rastroVideo.height,
            fps: rastroVideo.fps,
            bitrateBps: rastroVideo.bitrateBps,
            createFeedEvent: false,
          );
          rastroId = publishedRastro.id;
          rastroVideoUrl = publishedRastro.videoUrl;
          rastroThumbnailUrl = publishedRastro.thumbnailUrl;
        }

        final CircleEvent event = CircleEvent(
          id: eventId,
          circleId: circle.id,
          type: CircleEventType.checkIn,
          actorUid: user.uid,
          actorName: user.fullName,
          actorPhotoUrl: user.photoUrl,
          createdAt: createdAt,
          groupName: circle.name,
          groupNames: groupNames,
          message: submission.comment,
          rastroId: rastroId,
          rastroVideoUrl: rastroVideoUrl,
          rastroThumbnailUrl: rastroThumbnailUrl,
          placeName: submission.place.name,
          coordinate: submission.place.coordinate,
          address: submission.place.address ?? submission.currentAddress,
        );
        await events.addEvent(event);
        if (primaryEvent == null || circle.id == activeId) {
          primaryEvent = event;
        }
      }
      return primaryEvent;
    } finally {
      if (rastroVideo != null) {
        await _deleteTempFile(rastroVideo.outputPath);
        if (rastroVideo.thumbnailPath != null) {
          await _deleteTempFile(rastroVideo.thumbnailPath!);
        }
      }
    }
  }

  static Future<void> _deleteTempFile(String path) async {
    try {
      final File file = File(path);
      if (await file.exists()) await file.delete();
    } on Object {
      // Limpeza melhor-esforço de arquivo temporário.
    }
  }

  Future<CircleEvent?> publish() async {
    final CheckInSubmission? submission = takeSubmission();
    if (submission == null) return null;

    _status = CheckInSheetStatus.saving;
    _error = null;
    _notify();

    try {
      final CircleEvent? primaryEvent = await publishSubmission(
        submission,
        circles: _circles,
        events: _events,
        rastros: _rastros,
        clock: _clock,
      );
      if (_disposed) return primaryEvent;
      _status = primaryEvent != null
          ? CheckInSheetStatus.success
          : CheckInSheetStatus.ready;
      _notify();
      return primaryEvent;
    } on Object catch (e) {
      if (_disposed) return null;
      _published = false;
      _error = e;
      _status = CheckInSheetStatus.error;
      _notify();
      return null;
    }
  }

  static String _formatCoordinate(GeoCoordinate c) =>
      '${c.latitude.toStringAsFixed(4)}, ${c.longitude.toStringAsFixed(4)}';

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _searchDebounce?.cancel();
    super.dispose();
  }
}
