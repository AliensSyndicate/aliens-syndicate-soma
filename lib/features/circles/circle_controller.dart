import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/errors/app_exception.dart';
import '../../core/utils/geo.dart';
import '../../data/models/app_user.dart';
import '../../data/models/circle.dart';
import '../../data/models/circle_event.dart';
import '../../data/models/circle_member.dart';
import '../../data/models/connection_profile.dart';
import '../../data/models/event_comment.dart';
import '../../data/models/member_location.dart';
import '../../data/models/place.dart';
import '../../data/models/place_alert.dart';
import '../../data/repositories/cache_repository.dart';
import '../../data/repositories/circle_repository.dart';
import '../../data/repositories/connection_repository.dart';
import '../../data/repositories/event_repository.dart';
import '../../data/repositories/place_repository.dart';
import '../../services/location/location_tracker.dart';
import '../../services/notifications/alert_dispatcher.dart';
import '../session/session_controller.dart';
import '../settings/settings_controller.dart';

class CircleController extends ChangeNotifier {
  CircleController({
    required SessionController session,
    required SettingsController settings,
    required CircleRepository circles,
    required ConnectionRepository connections,
    required PlaceRepository places,
    required EventRepository events,
    required CacheRepository cache,
    required LocationTracker tracker,
    required AlertDispatcher alerts,
  }) : _session = session,
       _settings = settings,
       _circles = circles,
       _connections = connections,
       _places = places,
       _events = events,
       _cache = cache,
       _tracker = tracker,
       _dispatcher = alerts {
    _session.addListener(_sync);
    _settings.addListener(_pushTrackingContext);
    _hydrateCache();
  }

  final SessionController _session;
  final SettingsController _settings;
  final CircleRepository _circles;
  final ConnectionRepository _connections;
  final PlaceRepository _places;
  final EventRepository _events;
  final CacheRepository _cache;
  final LocationTracker _tracker;
  final AlertDispatcher _dispatcher;

  final Map<String, StreamSubscription<List<CircleMember>>> _memberSubs =
      <String, StreamSubscription<List<CircleMember>>>{};
  final Map<String, StreamSubscription<List<Place>>> _placeSubs =
      <String, StreamSubscription<List<Place>>>{};
  final Map<String, StreamSubscription<List<PlaceAlert>>> _alertSubs =
      <String, StreamSubscription<List<PlaceAlert>>>{};
  final Map<String, List<CircleMember>> _members =
      <String, List<CircleMember>>{};

  /// Última localização própria por círculo, mantida só neste aparelho
  /// (nunca publicada) para continuar desenhando o próprio pino ao pausar.
  final Map<String, MemberLocation> _lastOwnLocation =
      <String, MemberLocation>{};

  MemberLocation? lastOwnLocationIn(String circleId) =>
      _lastOwnLocation[circleId] ?? _cache.ownLocation(circleId);

  /// Expira de volta ao modo padrão se o observador desaparecer.
  static const Duration liveWatchLease = Duration(seconds: 60);

  static const Duration liveWatchRefresh = Duration(seconds: 30);

  final Map<String, List<Place>> _placesByCircle = <String, List<Place>>{};
  final Map<String, List<PlaceAlert>> _alertsByCircle =
      <String, List<PlaceAlert>>{};
  bool _started = false;
  String? _trackedUid;
  String? _watchedCircleId;
  String? _watchedMemberUid;
  Timer? _watchRenewTimer;
  Timer? _liveExpiryTimer;

  String? get uid => _session.session?.uid;
  AppUser? get user => _session.user;
  List<Circle> get circles => _session.circles;

  Circle? get activeCircle {
    final List<Circle> all = circles;
    if (all.isEmpty) return null;
    final String? preferred =
        user?.activeCircleId ?? _settings.value.lastSeenCircleId;
    return all.where((Circle c) => c.id == preferred).firstOrNull ?? all.first;
  }

  List<CircleMember> get members {
    final Circle? c = activeCircle;
    if (c == null) return const <CircleMember>[];
    final List<CircleMember> list = List<CircleMember>.of(
      _members[c.id] ?? const <CircleMember>[],
    );
    list.sort((CircleMember a, CircleMember b) {
      if (a.uid == uid) return -1;
      if (b.uid == uid) return 1;
      return a.firstName.toLowerCase().compareTo(b.firstName.toLowerCase());
    });
    return list;
  }

  /// Filtra apenas membros reais do grupo, ignorando perfis de teste no mapa.
  List<CircleMember> groupMembersOf(String circleId) {
    final Circle? group = circleById(circleId);
    return <CircleMember>[
      for (final CircleMember m in membersOf(circleId))
        if (group != null && group.hasMember(m.uid)) m,
    ];
  }

  List<CircleMember> membersOf(String circleId) {
    final List<CircleMember> list = List<CircleMember>.of(
      _members[circleId] ?? const <CircleMember>[],
    );
    list.sort((CircleMember a, CircleMember b) {
      if (a.uid == uid) return -1;
      if (b.uid == uid) return 1;
      return a.firstName.toLowerCase().compareTo(b.firstName.toLowerCase());
    });
    return list;
  }

  Circle? circleById(String circleId) =>
      circles.where((Circle c) => c.id == circleId).firstOrNull;

  CircleMember? get me =>
      members.where((CircleMember m) => m.uid == uid).firstOrNull;

  CircleMember? memberById(String memberUid) =>
      members.where((CircleMember m) => m.uid == memberUid).firstOrNull;

  List<Place> get places =>
      _placesByCircle[activeCircle?.id] ?? const <Place>[];

  Place? placeById(String id) =>
      places.where((Place p) => p.id == id).firstOrNull;

  List<PlaceAlert> get myAlerts =>
      (_alertsByCircle[activeCircle?.id] ?? const <PlaceAlert>[])
          .where((PlaceAlert a) => a.subscriberUid == uid)
          .toList();

  PlaceAlert alertFor(String placeId, String memberUid) {
    final PlaceAlert? existing = myAlerts
        .where(
          (PlaceAlert a) => a.placeId == placeId && a.memberUid == memberUid,
        )
        .firstOrNull;
    return existing ??
        PlaceAlert(
          circleId: activeCircle?.id ?? '',
          placeId: placeId,
          subscriberUid: uid ?? '',
          memberUid: memberUid,
          onArrive: false,
          onLeave: false,
        );
  }

  Set<String> get placesWithAlerts => myAlerts
      .where((PlaceAlert a) => a.isActive)
      .map((PlaceAlert a) => a.placeId)
      .toSet();

  void start() {
    if (_started) return;
    _started = true;
    _sync();
  }

  void _hydrateCache() {
    for (final Circle c in circles) {
      if (_members.containsKey(c.id)) continue;
      final List<CircleMember> cached = _cache.members(c.id);
      if (cached.isNotEmpty) _members[c.id] = cached;
    }
  }

  void _sync() {
    if (!_started) {
      _hydrateCache();
      notifyListeners();
      return;
    }
    final String? currentUid = uid;
    final Set<String> ids = circles.map((Circle c) => c.id).toSet();
    if (currentUid != _trackedUid) {
      _cancelAll();
      _trackedUid = currentUid;
    }
    for (final String id in _memberSubs.keys.toList()) {
      if (!ids.contains(id)) _cancelCircle(id);
    }
    for (final Circle c in circles) {
      if (_memberSubs.containsKey(c.id)) continue;
      final List<CircleMember> cached = _cache.members(c.id);
      if (cached.isNotEmpty) _members[c.id] = cached;
      _memberSubs[c.id] = _circles.watchMembers(c.id).listen((
        List<CircleMember> list,
      ) {
        _members[c.id] = list;
        unawaited(_cache.saveMembers(c.id, list));
        _pushTrackingContext();
        notifyListeners();
      }, onError: (Object e) => debugPrint('Members stream: $e'));
      _placeSubs[c.id] = _places.watchPlaces(c.id).listen((List<Place> list) {
        _placesByCircle[c.id] = list;
        _pushTrackingContext();
        notifyListeners();
      }, onError: (Object e) => debugPrint('Places stream: $e'));
      _alertSubs[c.id] = _places.watchAlerts(c.id).listen((
        List<PlaceAlert> list,
      ) {
        _alertsByCircle[c.id] = list;
        notifyListeners();
      }, onError: (Object e) => debugPrint('Alerts stream: $e'));
    }
    _dispatcher.update(
      uid: currentUid,
      circles: <String, String>{for (final Circle c in circles) c.id: c.name},
    );
    _pushTrackingContext();
    notifyListeners();
  }

  /// Informa ao círculo quem está selecionado no mapa para ativar rastreamento
  /// ao vivo (5 m / 2 s) no aparelho desse membro.
  void setLiveWatchedMember(String? memberUid) {
    final String? nextCircle = memberUid == null ? null : activeCircle?.id;
    final String? nextUid = nextCircle == null ? null : memberUid;
    if (nextCircle == _watchedCircleId && nextUid == _watchedMemberUid) return;
    final String? prevCircle = _watchedCircleId;
    final String? prevUid = _watchedMemberUid;
    _watchRenewTimer?.cancel();
    _watchRenewTimer = null;
    _watchedCircleId = nextCircle;
    _watchedMemberUid = nextUid;
    if (prevCircle != null && prevUid != null) {
      unawaited(_writeLiveWatch(prevCircle, prevUid, null));
    }
    if (nextCircle != null && nextUid != null) {
      unawaited(_renewLiveWatch());
      _watchRenewTimer = Timer.periodic(
        liveWatchRefresh,
        (_) => unawaited(_renewLiveWatch()),
      );
    }
    _pushTrackingContext();
  }

  Future<void> _renewLiveWatch() async {
    final String? circleId = _watchedCircleId;
    final String? memberUid = _watchedMemberUid;
    if (circleId == null || memberUid == null) return;
    await _writeLiveWatch(
      circleId,
      memberUid,
      DateTime.now().add(liveWatchLease),
    );
  }

  Future<void> _writeLiveWatch(
    String circleId,
    String memberUid,
    DateTime? until,
  ) async {
    try {
      await _circles.setLiveWatch(circleId, memberUid, until: until);
    } on Object catch (e) {
      debugPrint('Live watch update failed: $e');
    }
  }

  void _pushTrackingContext() {
    if (!_started) return;
    final String? id = uid;
    final AppUser? u = user;
    _liveExpiryTimer?.cancel();
    _liveExpiryTimer = null;
    if (id == null || u == null || _session.stage != SessionStage.ready) {
      unawaited(_tracker.updateContext(null));
      return;
    }
    final DateTime now = DateTime.now();
    final List<String> sharing = <String>[];
    DateTime? latestWatchUntil;
    for (final Circle c in circles) {
      final CircleMember? self = (_members[c.id] ?? const <CircleMember>[])
          .where((CircleMember m) => m.uid == id)
          .firstOrNull;
      if (self == null || !self.sharingLocation) continue;
      sharing.add(c.id);
      if (self.isLiveWatchedAt(now)) {
        final DateTime until = self.liveWatchUntil!;
        if (latestWatchUntil == null || until.isAfter(latestWatchUntil)) {
          latestWatchUntil = until;
        }
      }
    }
    final bool watchingSelf =
        _watchedMemberUid == id &&
        _watchedCircleId != null &&
        sharing.contains(_watchedCircleId);
    final bool liveMode = watchingSelf || latestWatchUntil != null;
    if (latestWatchUntil != null) {
      final Duration remaining =
          latestWatchUntil.difference(now) + const Duration(milliseconds: 250);
      _liveExpiryTimer = Timer(
        remaining.isNegative ? Duration.zero : remaining,
        _pushTrackingContext,
      );
    }
    unawaited(
      _tracker.updateContext(
        TrackingContext(
          uid: id,
          displayName: u.firstName,
          sharingCircleIds: sharing,
          placesByCircle: Map<String, List<Place>>.of(_placesByCircle),
          lowBatteryAlertsEnabled: _settings.value.lowBatteryAlertsEnabled,
          liveMode: liveMode,
        ),
      ),
    );
  }

  Future<Circle> createCircle(String name) async {
    final AppUser owner = _requireUser();
    final Circle circle = await _circles.createCircle(name: name, owner: owner);
    await _session.setActiveCircle(circle.id);
    return circle;
  }

  Future<void> switchCircle(String circleId) =>
      _session.setActiveCircle(circleId);

  Future<void> updateGroup(
    String circleId, {
    String? name,
    String? description,
  }) => _circles.updateGroup(circleId, name: name, description: description);

  Future<String> uploadGroupPhoto(String circleId, Uint8List bytes) =>
      _circles.uploadGroupPhoto(circleId, bytes);

  Stream<List<ConnectionProfile>> watchConnections() {
    final String? id = uid;
    if (id == null) return const Stream<List<ConnectionProfile>>.empty();
    return _connections.watchConnections(id);
  }

  /// Novos membros entram com o compartilhamento desativado.
  Future<void> addMember(String circleId, ConnectionProfile person) =>
      _circles.addMember(circleId, adder: _requireUser(), person: person);

  Future<void> leaveGroup(String circleId) async {
    final bool wasActive = activeCircle?.id == circleId;
    await _circles.leaveCircle(circleId, _requireUser().uid);
    if (!wasActive) return;
    final Circle? next = circles
        .where((Circle x) => x.id != circleId)
        .firstOrNull;
    if (next != null) await _session.setActiveCircle(next.id);
  }

  Future<void> removeMember(String circleId, String uid) =>
      _circles.removeMember(circleId, uid);

  bool sharingIn(String circleId) =>
      (_members[circleId] ?? const <CircleMember>[])
          .where((CircleMember m) => m.uid == uid)
          .firstOrNull
          ?.sharingLocation ??
      true;

  Future<void> setLocationSharing(
    String circleId, {
    required bool enabled,
  }) async {
    _rememberOwnLocation(circleId, enabled: enabled);
    await _circles.setLocationSharing(
      circleId,
      _requireUser().uid,
      enabled: enabled,
    );
  }

  /// Salva a última posição local antes de pausar para manter o pino no mapa.
  void _rememberOwnLocation(String circleId, {required bool enabled}) {
    if (enabled) return;
    final MemberLocation? last = (_members[circleId] ?? const <CircleMember>[])
        .where((CircleMember m) => m.uid == uid)
        .firstOrNull
        ?.location;
    if (last == null) return;
    _lastOwnLocation[circleId] = last;
    unawaited(_cache.saveOwnLocation(circleId, last));
  }

  /// Só é true após carregar os membros de todos os círculos, evitando o
  /// padrão otimista de [sharingAnywhere].
  bool get sharingLoaded =>
      circles.isNotEmpty &&
      circles.every((Circle c) => _members.containsKey(c.id));

  bool get sharingAnywhere => circles.any((Circle c) => sharingIn(c.id));

  Future<void> setSharingEverywhere(bool enabled) async {
    final String ownUid = _requireUser().uid;
    for (final Circle c in circles) {
      if (sharingIn(c.id) == enabled) continue;
      _rememberOwnLocation(c.id, enabled: enabled);
      await _circles.setLocationSharing(c.id, ownUid, enabled: enabled);
    }
  }

  Future<Place> savePlace({
    String? id,
    required String name,
    required GeoCoordinate center,
    required double radiusMeters,
    PlaceCategory category = PlaceCategory.other,
    PlaceSchedule? schedule,
    bool clearSchedule = false,
    String? address,
    Map<String, ({bool onArrive, bool onLeave})>? initialAlerts,
  }) async {
    final Circle c = _requireCircle();
    final Place? existing = id == null ? null : placeById(id);
    final Place place =
        existing?.copyWith(
          name: name.trim(),
          center: center,
          radiusMeters: radiusMeters,
          category: category,
          schedule: schedule,
          clearSchedule: clearSchedule,
          address: address,
        ) ??
        Place(
          id: _places.newPlaceId(c.id),
          circleId: c.id,
          name: name.trim(),
          center: center,
          radiusMeters: radiusMeters,
          category: category,
          schedule: schedule,
          address: address,
          createdBy: _requireUser().uid,
          createdAt: DateTime.now(),
        );
    final Place saved = await _places.savePlace(place);
    if (existing == null) {
      for (final CircleMember m in members.where(
        (CircleMember m) => m.uid != uid && m.sharingLocation,
      )) {
        final ({bool onArrive, bool onLeave})? configured =
            initialAlerts?[m.uid];
        final bool onArrive = configured?.onArrive ?? (initialAlerts == null);
        final bool onLeave = configured?.onLeave ?? (initialAlerts == null);
        if (onArrive || onLeave) {
          await _places.saveAlert(
            alertFor(saved.id, m.uid).copyWith(
              onArrive: onArrive,
              onLeave: onLeave,
            ),
          );
        }
      }
    }
    return saved;
  }

  Future<void> deletePlace(String placeId) =>
      _places.deletePlace(_requireCircle().id, placeId);

  Future<void> setAlert(
    String placeId,
    String memberUid, {
    bool? onArrive,
    bool? onLeave,
  }) async {
    final PlaceAlert updated = alertFor(
      placeId,
      memberUid,
    ).copyWith(onArrive: onArrive, onLeave: onLeave);
    await _places.saveAlert(updated);
  }

  Stream<List<CircleEvent>> recentEvents(Duration window) {
    final Circle? c = activeCircle;
    if (c == null) return const Stream<List<CircleEvent>>.empty();
    return _events.watchEvents(c.id, DateTime.now().subtract(window));
  }

  Stream<List<EventComment>> watchComments(String eventId) {
    final Circle? c = activeCircle;
    if (c == null) return const Stream<List<EventComment>>.empty();
    return _events.watchComments(c.id, eventId);
  }

  /// Ao responder outro membro, grava também [CircleEventType.commentReply]
  /// para o [AlertDispatcher] notificá-lo.
  Future<EventComment> addComment({
    required String eventId,
    required String text,
    String? parentCommentId,
    String? replyToUid,
  }) async {
    final Circle c = _requireCircle();
    final AppUser u = _requireUser();
    final String trimmed = text.trim();
    final EventComment comment = EventComment(
      id: _events.newCommentId(c.id, eventId),
      circleId: c.id,
      eventId: eventId,
      authorUid: u.uid,
      authorName: u.fullName,
      authorPhotoUrl: u.photoUrl,
      text: trimmed,
      createdAt: DateTime.now(),
      parentCommentId: parentCommentId,
    );
    await _events.addComment(comment);

    if (parentCommentId != null &&
        replyToUid != null &&
        replyToUid.isNotEmpty &&
        replyToUid != u.uid) {
      try {
        await _events.addEvent(
          CircleEvent(
            id: _events.newEventId(c.id),
            circleId: c.id,
            type: CircleEventType.commentReply,
            actorUid: u.uid,
            actorName: u.fullName,
            actorPhotoUrl: u.photoUrl,
            targetUid: replyToUid,
            targetEventId: eventId,
            message: trimmed,
            createdAt: DateTime.now(),
          ),
        );
      } on Object catch (e) {
        debugPrint('Reply notification event failed: $e');
      }
    }
    return comment;
  }

  AppUser _requireUser() {
    final AppUser? u = user;
    if (u == null) throw const AppException(AppErrorCode.sessionExpired);
    return u;
  }

  Circle _requireCircle() {
    final Circle? c = activeCircle;
    if (c == null) throw const AppException(AppErrorCode.notFound);
    return c;
  }

  void _cancelCircle(String id) {
    _memberSubs.remove(id)?.cancel();
    _placeSubs.remove(id)?.cancel();
    _alertSubs.remove(id)?.cancel();
    _members.remove(id);
    _placesByCircle.remove(id);
    _alertsByCircle.remove(id);
  }

  void _cancelAll() {
    for (final String id in _memberSubs.keys.toList()) {
      _cancelCircle(id);
    }
  }

  @override
  void dispose() {
    _watchRenewTimer?.cancel();
    _liveExpiryTimer?.cancel();
    final String? prevCircle = _watchedCircleId;
    final String? prevUid = _watchedMemberUid;
    _watchedCircleId = null;
    _watchedMemberUid = null;
    if (prevCircle != null && prevUid != null) {
      unawaited(_writeLiveWatch(prevCircle, prevUid, null));
    }
    _session.removeListener(_sync);
    _settings.removeListener(_pushTrackingContext);
    _cancelAll();
    super.dispose();
  }
}
