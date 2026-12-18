import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/errors/app_exception.dart';
import '../../core/utils/geo.dart';
import '../../data/models/app_user.dart';
import '../../data/models/group.dart';
import '../../data/models/group_event.dart';
import '../../data/models/group_member.dart';
import '../../data/models/connection_profile.dart';
import '../../data/models/member_location.dart';
import '../../data/models/place.dart';
import '../../data/models/place_alert.dart';
import '../../data/repositories/cache_repository.dart';
import '../../data/repositories/group_repository.dart';
import '../../data/repositories/connection_repository.dart';
import '../../data/repositories/event_repository.dart';
import '../../data/repositories/place_repository.dart';
import '../../data/models/group_invite.dart';
import '../../data/repositories/invite_repository.dart';
import '../../data/repositories/privacy_repository.dart';
import '../../domain/privacy/sharing_level.dart';
import '../../services/location/location_tracker.dart';
import '../../services/notifications/alert_dispatcher.dart';
import '../../data/repositories/subscription_repository.dart';
import '../../domain/plus/group_subscription.dart';
import '../session/session_controller.dart';
import '../settings/settings_controller.dart';

class GroupController extends ChangeNotifier {
  GroupController({
    required SessionController session,
    required SettingsController settings,
    required GroupRepository groups,
    required ConnectionRepository connections,
    required PrivacyRepository privacy,
    required InviteRepository invites,
    required SubscriptionRepository subscriptions,
    required PlaceRepository places,
    required EventRepository events,
    required CacheRepository cache,
    required LocationTracker tracker,
    required AlertDispatcher alerts,
  }) : _session = session,
       _settings = settings,
       _groups = groups,
       _connections = connections,
       _privacy = privacy,
       _invites = invites,
       _subscriptions = subscriptions,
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
  final GroupRepository _groups;
  final ConnectionRepository _connections;
  final PrivacyRepository _privacy;
  final InviteRepository _invites;
  final SubscriptionRepository _subscriptions;
  final PlaceRepository _places;
  final EventRepository _events;
  final CacheRepository _cache;
  final LocationTracker _tracker;
  final AlertDispatcher _dispatcher;

  final Map<String, StreamSubscription<List<GroupMember>>> _memberSubs =
      <String, StreamSubscription<List<GroupMember>>>{};
  final Map<String, StreamSubscription<List<Place>>> _placeSubs =
      <String, StreamSubscription<List<Place>>>{};
  final Map<String, StreamSubscription<List<PlaceAlert>>> _alertSubs =
      <String, StreamSubscription<List<PlaceAlert>>>{};
  final Map<String, List<GroupMember>> _members =
      <String, List<GroupMember>>{};
  final Map<String, StreamSubscription<GroupSubscription?>> _subscriptionSubs =
      <String, StreamSubscription<GroupSubscription?>>{};
  final Map<String, GroupSubscription> _subscriptionOf =
      <String, GroupSubscription>{};

  /// Assinatura Plus do grupo, ou `null` se for um grupo comum.
  GroupSubscription? subscriptionOf(String groupId) => _subscriptionOf[groupId];

  /// Plus em dia (ou em tolerância): os recursos Plus do grupo estão liberados.
  bool isPlusActive(String groupId) {
    final GroupSubscription? s = _subscriptionOf[groupId];
    return s != null && DateTime.now().isBefore(s.activeUntil);
  }

  /// Última localização própria por círculo, mantida só neste aparelho
  /// (nunca publicada) para continuar desenhando o próprio pino ao pausar.
  final Map<String, MemberLocation> _lastOwnLocation =
      <String, MemberLocation>{};

  MemberLocation? lastOwnLocationIn(String groupId) =>
      _lastOwnLocation[groupId] ?? _cache.ownLocation(groupId);

  /// Expira de volta ao modo padrão se o observador desaparecer.
  static const Duration liveWatchLease = Duration(seconds: 60);

  static const Duration liveWatchRefresh = Duration(seconds: 30);

  final Map<String, List<Place>> _placesByGroup = <String, List<Place>>{};
  List<Place> _ownPlaces = const <Place>[];
  StreamSubscription<List<Place>>? _ownPlacesSub;
  String? _ownPlacesUid;
  final Map<String, List<PlaceAlert>> _alertsByGroup =
      <String, List<PlaceAlert>>{};
  bool _started = false;
  String? _trackedUid;
  String? _watchedGroupId;
  String? _watchedMemberUid;
  Timer? _watchRenewTimer;
  Timer? _liveExpiryTimer;

  String? get uid => _session.session?.uid;
  AppUser? get user => _session.user;
  List<Group> get groups => _session.groups;

  /// Falso enquanto a lista de grupos ainda não chegou (mostrar skeleton).
  bool get groupsLoaded => _session.groupsLoaded;

  Group? get activeGroup {
    final List<Group> all = groups;
    if (all.isEmpty) return null;
    final String? preferred =
        user?.activeGroupId ?? _settings.value.lastSeenGroupId;
    return all.where((Group c) => c.id == preferred).firstOrNull ?? all.first;
  }

  List<GroupMember> get members {
    final Group? c = activeGroup;
    if (c == null) return const <GroupMember>[];
    final List<GroupMember> list = List<GroupMember>.of(
      _members[c.id] ?? const <GroupMember>[],
    );
    list.sort((GroupMember a, GroupMember b) {
      if (a.uid == uid) return -1;
      if (b.uid == uid) return 1;
      return a.firstName.toLowerCase().compareTo(b.firstName.toLowerCase());
    });
    return list;
  }

  /// Filtra apenas membros reais do grupo, ignorando perfis de teste no mapa.
  List<GroupMember> groupMembersOf(String groupId) {
    final Group? group = groupById(groupId);
    return <GroupMember>[
      for (final GroupMember m in membersOf(groupId))
        if (group != null && group.hasMember(m.uid)) m,
    ];
  }

  List<GroupMember> membersOf(String groupId) {
    final List<GroupMember> list = List<GroupMember>.of(
      _members[groupId] ?? const <GroupMember>[],
    );
    list.sort((GroupMember a, GroupMember b) {
      if (a.uid == uid) return -1;
      if (b.uid == uid) return 1;
      return a.firstName.toLowerCase().compareTo(b.firstName.toLowerCase());
    });
    return list;
  }

  Group? groupById(String groupId) =>
      groups.where((Group c) => c.id == groupId).firstOrNull;

  GroupMember? get me =>
      members.where((GroupMember m) => m.uid == uid).firstOrNull;

  GroupMember? memberById(String memberUid) =>
      members.where((GroupMember m) => m.uid == memberUid).firstOrNull;

  /// Locais que aparecem no mapa: os compartilhados com o grupo ativo mais os
  /// meus que não estão nele (privados ou de outros grupos), só para mim.
  List<Place> get places {
    final List<Place> shared =
        _placesByGroup[activeGroup?.id] ?? const <Place>[];
    final Set<String> ids = shared.map((Place p) => p.id).toSet();
    return <Place>[
      ...shared,
      for (final Place p in _ownPlaces)
        if (!ids.contains(p.id)) p,
    ];
  }

  /// Todos os meus locais (privados e compartilhados).
  List<Place> get myPlaces => List<Place>.unmodifiable(_ownPlaces);

  /// Locais de outras pessoas compartilhados com o grupo ativo (somente leitura).
  List<Place> get sharedWithMe => <Place>[
    for (final Place p in _placesByGroup[activeGroup?.id] ?? const <Place>[])
      if (p.createdBy != uid) p,
  ];

  /// O local do dono (com os grupos compartilhados). Locais antigos, criados
  /// antes do modelo por usuário, ainda só existem como cópia no grupo: o dono
  /// os "adota" aqui.
  Place? ownPlaceById(String id) => _masterFor(id);

  Place? _masterFor(String id) {
    final Place? own = _ownPlaces.where((Place p) => p.id == id).firstOrNull;
    if (own != null) return own;
    for (final MapEntry<String, List<Place>> e in _placesByGroup.entries) {
      final Place? legacy = e.value
          .where((Place p) => p.id == id && p.createdBy == uid)
          .firstOrNull;
      if (legacy != null) {
        return legacy.copyWith(groupId: '', sharedGroupIds: <String>[e.key]);
      }
    }
    return null;
  }

  Place? placeById(String id) =>
      places.where((Place p) => p.id == id).firstOrNull;

  List<PlaceAlert> get myAlerts =>
      (_alertsByGroup[activeGroup?.id] ?? const <PlaceAlert>[])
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
          groupId: activeGroup?.id ?? '',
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
    for (final Group c in groups) {
      if (_members.containsKey(c.id)) continue;
      final List<GroupMember> cached = _cache.members(c.id);
      if (cached.isNotEmpty) _members[c.id] = cached;
    }
  }

  // ---- Convites -----------------------------------------------------------

  Future<CreatedInvite> createInvite(String groupId, {Duration? ttl}) =>
      _invites.createInvite(groupId, ttl: ttl);

  Future<void> revokeInvite(String groupId, String inviteId) =>
      _invites.revokeInvite(groupId, inviteId);

  Stream<List<GroupInvite>> watchInvites(String groupId) =>
      _invites.watchInvites(groupId);

  Future<InvitePreview> previewInvite(String token) => _invites.preview(token);

  Future<JoinRequestStatus> requestJoin(String token) =>
      _invites.requestJoin(token);

  Future<void> cancelJoinRequest(String token) =>
      _invites.cancelRequest(token);

  Stream<List<JoinRequest>> watchJoinRequests(String groupId) =>
      _invites.watchPendingRequests(groupId);

  Future<void> decideJoinRequest(
    String groupId,
    String requesterUid, {
    required bool approve,
  }) => _invites.decide(groupId, requesterUid, approve: approve);

  // ---- Privacidade -------------------------------------------------------

  SharingPrefs _prefs = const SharingPrefs();
  StreamSubscription<SharingPrefs>? _prefsSub;
  Timer? _temporaryTimer;
  String? _prefsUid;

  /// Preferências da própria pessoa: nível por conexão e pausa temporária.
  SharingPrefs get prefs => _prefs;

  /// O que [viewerUid] enxerga de mim. Restrição explícita vence o grupo.
  SharingLevel levelFor(String viewerUid) => _prefs.levelFor(viewerUid);

  Future<void> setDefaultLevel(SharingLevel level) => _savePrefs(
    SharingPrefs(
      defaultLevel: level,
      levels: _prefs.levels,
      temporary: _prefs.temporary,
    ),
  );

  Future<void> setLevel(String viewerUid, SharingLevel level) =>
      _savePrefs(_prefs.withLevel(viewerUid, level));

  Future<void> _savePrefs(SharingPrefs next) async {
    final String id = _requireUser().uid;
    final SharingPrefs before = _prefs;
    _prefs = next;
    notifyListeners();
    try {
      await _privacy.save(id, next);
    } on Object {
      _prefs = before;
      notifyListeners();
      rethrow;
    }
  }

  void _watchOwnPlaces(String? currentUid) {
    if (_ownPlacesUid == currentUid && _ownPlacesSub != null) return;
    _ownPlacesSub?.cancel();
    _ownPlacesSub = null;
    _ownPlacesUid = currentUid;
    _ownPlaces = const <Place>[];
    if (currentUid == null) return;
    _ownPlacesSub = _places.watchOwnPlaces(currentUid).listen((
      List<Place> list,
    ) {
      _ownPlaces = list;
      notifyListeners();
    }, onError: (Object e) => debugPrint('Own places stream: $e'));
  }

  void _watchPrefs(String? currentUid) {
    if (_prefsUid == currentUid && _prefsSub != null) return;
    _prefsSub?.cancel();
    _prefsSub = null;
    _temporaryTimer?.cancel();
    _prefsUid = currentUid;
    _prefs = const SharingPrefs();
    if (currentUid == null) return;
    _prefsSub = _privacy
        .watch(currentUid)
        .listen((SharingPrefs p) {
          _prefs = p;
          _armTemporary();
          notifyListeners();
        }, onError: (Object e) => debugPrint('Privacy stream: $e'));
  }

  /// Compartilhar por um tempo: liga o compartilhamento em todos os grupos até
  /// [duration] e depois volta cada grupo ao estado em que estava.
  Future<void> startTemporarySharing(Duration duration) async {
    final String id = _requireUser().uid;
    // Mantém o estado original se já houver uma janela em andamento.
    final Map<String, bool> previous =
        _prefs.temporary?.previous ??
        <String, bool>{for (final Group g in groups) g.id: sharingIn(g.id)};
    final TemporarySharing window = TemporarySharing(
      groupIds: <String>[for (final Group g in groups) g.id],
      until: DateTime.now().add(duration),
      previous: previous,
    );
    await _savePrefs(_prefs.withTemporary(window));
    for (final Group g in groups) {
      if (sharingIn(g.id)) continue;
      await _groups.setLocationSharing(g.id, id, enabled: true);
    }
    _armTemporary();
  }

  /// Encerra a janela temporária agora e restaura o estado anterior.
  Future<void> stopTemporarySharing() async {
    final TemporarySharing? t = _prefs.temporary;
    if (t == null) return;
    final String id = _requireUser().uid;
    _temporaryTimer?.cancel();
    await _savePrefs(_prefs.withTemporary(null));
    for (final String gid in t.groupIds) {
      // Só restaura grupos que ainda existem; os criados depois ficam como estão.
      if (groupById(gid) == null) continue;
      final bool was = t.previous[gid] ?? false;
      if (sharingIn(gid) == was) continue;
      _rememberOwnLocation(gid, enabled: was);
      await _groups.setLocationSharing(gid, id, enabled: was);
    }
  }

  void _armTemporary() {
    _temporaryTimer?.cancel();
    final TemporarySharing? t = _prefs.temporary;
    if (t == null) return;
    final DateTime now = DateTime.now();
    if (t.isExpiredAt(now)) {
      unawaited(stopTemporarySharing());
      return;
    }
    _temporaryTimer = Timer(t.until.difference(now), () {
      unawaited(stopTemporarySharing());
    });
  }

  void _sync() {
    if (!_started) {
      _hydrateCache();
      notifyListeners();
      return;
    }
    final String? currentUid = uid;
    final Set<String> ids = groups.map((Group c) => c.id).toSet();
    if (currentUid != _trackedUid) {
      _cancelAll();
      _trackedUid = currentUid;
    }
    _watchPrefs(currentUid);
    _watchOwnPlaces(currentUid);
    for (final String id in _memberSubs.keys.toList()) {
      if (!ids.contains(id)) _cancelGroup(id);
    }
    for (final Group c in groups) {
      if (_memberSubs.containsKey(c.id)) continue;
      final List<GroupMember> cached = _cache.members(c.id);
      if (cached.isNotEmpty) _members[c.id] = cached;
      _memberSubs[c.id] = _groups.watchMembers(c.id, viewerUid: uid).listen((
        List<GroupMember> list,
      ) {
        _members[c.id] = list;
        unawaited(_cache.saveMembers(c.id, list));
        _pushTrackingContext();
        notifyListeners();
      }, onError: (Object e) => debugPrint('Members stream: $e'));
      _subscriptionSubs[c.id] = _subscriptions.watchForGroup(c.id).listen((
        GroupSubscription? s,
      ) {
        if (s == null) {
          _subscriptionOf.remove(c.id);
        } else {
          _subscriptionOf[c.id] = s;
        }
        _pushTrackingContext();
        notifyListeners();
      }, onError: (Object e) => debugPrint('Subscription stream: $e'));
      _placeSubs[c.id] = _places.watchPlaces(c.id).listen((List<Place> list) {
        _placesByGroup[c.id] = list;
        _pushTrackingContext();
        notifyListeners();
      }, onError: (Object e) => debugPrint('Places stream: $e'));
      _alertSubs[c.id] = _places.watchAlerts(c.id).listen((
        List<PlaceAlert> list,
      ) {
        _alertsByGroup[c.id] = list;
        notifyListeners();
      }, onError: (Object e) => debugPrint('Alerts stream: $e'));
    }
    _dispatcher.update(
      uid: currentUid,
      groups: <String, String>{for (final Group c in groups) c.id: c.name},
    );
    _pushTrackingContext();
    notifyListeners();
  }

  /// Informa ao círculo quem está selecionado no mapa para ativar rastreamento
  /// ao vivo (5 m / 2 s) no aparelho desse membro.
  void setLiveWatchedMember(String? memberUid) {
    final String? nextGroup = memberUid == null ? null : activeGroup?.id;
    final String? nextUid = nextGroup == null ? null : memberUid;
    if (nextGroup == _watchedGroupId && nextUid == _watchedMemberUid) return;
    final String? prevGroup = _watchedGroupId;
    final String? prevUid = _watchedMemberUid;
    _watchRenewTimer?.cancel();
    _watchRenewTimer = null;
    _watchedGroupId = nextGroup;
    _watchedMemberUid = nextUid;
    if (prevGroup != null && prevUid != null) {
      unawaited(_writeLiveWatch(prevGroup, prevUid, null));
    }
    if (nextGroup != null && nextUid != null) {
      unawaited(_renewLiveWatch());
      _watchRenewTimer = Timer.periodic(
        liveWatchRefresh,
        (_) => unawaited(_renewLiveWatch()),
      );
    }
    _pushTrackingContext();
  }

  Future<void> _renewLiveWatch() async {
    final String? groupId = _watchedGroupId;
    final String? memberUid = _watchedMemberUid;
    if (groupId == null || memberUid == null) return;
    await _writeLiveWatch(
      groupId,
      memberUid,
      DateTime.now().add(liveWatchLease),
    );
  }

  Future<void> _writeLiveWatch(
    String groupId,
    String memberUid,
    DateTime? until,
  ) async {
    try {
      await _groups.setLiveWatch(groupId, memberUid, until: until);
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
    for (final Group c in groups) {
      final GroupMember? self = (_members[c.id] ?? const <GroupMember>[])
          .where((GroupMember m) => m.uid == id)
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
        _watchedGroupId != null &&
        sharing.contains(_watchedGroupId);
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
          sharingGroupIds: sharing,
          historyGroupIds: <String>[
            for (final String g in sharing)
              if (isPlusActive(g)) g,
          ],
          placesByGroup: Map<String, List<Place>>.of(_placesByGroup),
          lowBatteryAlertsEnabled: _settings.value.lowBatteryAlertsEnabled,
          liveMode: liveMode,
        ),
      ),
    );
  }

  Future<Group> createGroup(String name) async {
    final AppUser owner = _requireUser();
    final Group group = await _groups.createGroup(name: name, owner: owner);
    await _session.setActiveGroup(group.id);
    return group;
  }

  Future<void> switchGroup(String groupId) =>
      _session.setActiveGroup(groupId);

  Future<void> updateGroup(
    String groupId, {
    String? name,
    String? description,
  }) => _groups.updateGroup(groupId, name: name, description: description);

  Future<String> uploadGroupPhoto(String groupId, Uint8List bytes) =>
      _groups.uploadGroupPhoto(groupId, bytes);

  Stream<List<ConnectionProfile>> watchConnections() {
    final String? id = uid;
    if (id == null) return const Stream<List<ConnectionProfile>>.empty();
    return _connections.watchConnections(id);
  }

  /// Novos membros entram com o compartilhamento desativado.
  Future<void> addMember(String groupId, ConnectionProfile person) =>
      _groups.addMember(groupId, adder: _requireUser(), person: person);

  Future<void> leaveGroup(String groupId) async {
    final bool wasActive = activeGroup?.id == groupId;
    await _groups.leaveGroup(groupId, _requireUser().uid);
    if (!wasActive) return;
    final Group? next = groups
        .where((Group x) => x.id != groupId)
        .firstOrNull;
    if (next != null) await _session.setActiveGroup(next.id);
  }

  Future<void> removeMember(String groupId, String uid) =>
      _groups.removeMember(groupId, uid);

  bool sharingIn(String groupId) =>
      (_members[groupId] ?? const <GroupMember>[])
          .where((GroupMember m) => m.uid == uid)
          .firstOrNull
          ?.sharingLocation ??
      true;

  Future<void> setLocationSharing(
    String groupId, {
    required bool enabled,
  }) async {
    _rememberOwnLocation(groupId, enabled: enabled);
    await _groups.setLocationSharing(
      groupId,
      _requireUser().uid,
      enabled: enabled,
    );
  }

  /// Salva a última posição local antes de pausar para manter o pino no mapa.
  void _rememberOwnLocation(String groupId, {required bool enabled}) {
    if (enabled) return;
    final MemberLocation? last = (_members[groupId] ?? const <GroupMember>[])
        .where((GroupMember m) => m.uid == uid)
        .firstOrNull
        ?.location;
    if (last == null) return;
    _lastOwnLocation[groupId] = last;
    unawaited(_cache.saveOwnLocation(groupId, last));
  }

  /// Só é true após carregar os membros de todos os círculos, evitando o
  /// padrão otimista de [sharingAnywhere].
  bool get sharingLoaded =>
      groups.isNotEmpty &&
      groups.every((Group c) => _members.containsKey(c.id));

  /// Há uma janela de compartilhamento temporário em andamento.
  bool get hasTemporarySharing => _prefs.temporary != null;

  bool get sharingAnywhere => groups.any((Group c) => sharingIn(c.id));

  Future<void> setSharingEverywhere(bool enabled) async {
    final String ownUid = _requireUser().uid;
    for (final Group c in groups) {
      if (sharingIn(c.id) == enabled) continue;
      _rememberOwnLocation(c.id, enabled: enabled);
      await _groups.setLocationSharing(c.id, ownUid, enabled: enabled);
    }
  }

  /// Salva um local do usuário. Locais são privados ("Somente eu") a menos que
  /// [shareWith] liste grupos dos quais a pessoa participa. Em edição, `null`
  /// mantém os grupos atuais.
  Future<Place> savePlace({
    String? id,
    required String name,
    required GeoCoordinate center,
    required double radiusMeters,
    PlaceCategory category = PlaceCategory.other,
    PlaceSchedule? schedule,
    bool clearSchedule = false,
    String? address,
    Set<String>? shareWith,
    Map<String, ({bool onArrive, bool onLeave})>? initialAlerts,
    Uint8List? photoBytes,
    bool clearPhoto = false,
  }) async {
    final String me = _requireUser().uid;
    final Place? existing = id == null ? null : _masterFor(id);
    if (id != null && existing == null) {
      throw const AppException(AppErrorCode.permissionDenied);
    }
    final Set<String> mine = groups.map((Group g) => g.id).toSet();
    final List<String> shared = <String>[
      for (final String g in (shareWith ?? existing?.sharedGroupIds.toSet() ?? <String>{}))
        if (mine.contains(g) || (existing?.sharedGroupIds.contains(g) ?? false)) g,
    ]..sort();
    final String placeId = existing?.id ?? _places.newPlaceId(me);
    final String? photoUrl = photoBytes == null
        ? null
        : await _places.uploadPlacePhoto(me, placeId, photoBytes);
    final Place place =
        existing?.copyWith(
          name: name.trim(),
          center: center,
          radiusMeters: radiusMeters,
          category: category,
          schedule: schedule,
          clearSchedule: clearSchedule,
          address: address,
          sharedGroupIds: shared,
          photoUrl: photoUrl,
          clearPhoto: clearPhoto && photoBytes == null,
        ) ??
        Place(
          id: placeId,
          groupId: '',
          name: name.trim(),
          center: center,
          radiusMeters: radiusMeters,
          category: category,
          schedule: schedule,
          address: address,
          createdBy: me,
          createdAt: DateTime.now(),
          sharedGroupIds: shared,
          photoUrl: photoUrl,
        );
    final Place saved = await _places.saveOwnPlace(
      place,
      previousShared: existing?.sharedGroupIds ?? const <String>[],
    );
    final String? active = activeGroup?.id;
    if (existing == null && active != null && shared.contains(active)) {
      for (final GroupMember m in members.where(
        (GroupMember m) => m.uid != uid && m.sharingLocation,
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

  /// Muda só com quem o local é compartilhado.
  Future<Place> setPlaceSharing(String placeId, Set<String> groupIds) async {
    final Place? p = _masterFor(placeId);
    if (p == null) {
      throw const AppException(AppErrorCode.permissionDenied);
    }
    return savePlace(
      id: placeId,
      name: p.name,
      center: p.center,
      radiusMeters: p.radiusMeters,
      category: p.category,
      schedule: p.schedule,
      address: p.address,
      shareWith: groupIds,
    );
  }

  Future<void> deletePlace(String placeId) async {
    final Place? existing = _masterFor(placeId);
    if (existing == null) {
      throw const AppException(AppErrorCode.permissionDenied);
    }
    await _places.deleteOwnPlace(existing);
  }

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

  Stream<List<GroupEvent>> recentEvents(Duration window) {
    final Group? c = activeGroup;
    if (c == null) return const Stream<List<GroupEvent>>.empty();
    return _events.watchEvents(c.id, DateTime.now().subtract(window));
  }

  AppUser _requireUser() {
    final AppUser? u = user;
    if (u == null) throw const AppException(AppErrorCode.sessionExpired);
    return u;
  }

  void _cancelGroup(String id) {
    _memberSubs.remove(id)?.cancel();
    _placeSubs.remove(id)?.cancel();
    _alertSubs.remove(id)?.cancel();
    _subscriptionSubs.remove(id)?.cancel();
    _subscriptionOf.remove(id);
    _members.remove(id);
    _placesByGroup.remove(id);
    _alertsByGroup.remove(id);
  }

  void _cancelAll() {
    for (final String id in _memberSubs.keys.toList()) {
      _cancelGroup(id);
    }
  }

  @override
  void dispose() {
    _watchRenewTimer?.cancel();
    _liveExpiryTimer?.cancel();
    final String? prevGroup = _watchedGroupId;
    final String? prevUid = _watchedMemberUid;
    _watchedGroupId = null;
    _watchedMemberUid = null;
    if (prevGroup != null && prevUid != null) {
      unawaited(_writeLiveWatch(prevGroup, prevUid, null));
    }
    _prefsSub?.cancel();
    _ownPlacesSub?.cancel();
    _temporaryTimer?.cancel();
    _session.removeListener(_sync);
    _settings.removeListener(_pushTrackingContext);
    _cancelAll();
    super.dispose();
  }
}
