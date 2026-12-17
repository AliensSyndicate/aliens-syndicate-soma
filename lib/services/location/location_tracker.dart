import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/utils/clock.dart';
import '../../core/utils/geo.dart';
import '../../data/models/group_event.dart';
import '../../data/models/location_point.dart';
import '../../data/models/member_location.dart';
import '../../data/models/place.dart';
import '../../data/repositories/group_repository.dart';
import '../../data/repositories/event_repository.dart';
import '../../data/repositories/history_repository.dart';
import '../../data/repositories/pending_sync_repository.dart';
import '../../domain/geofence/geofence_engine.dart';
import '../../domain/presence/member_status.dart';
import '../device/battery_source.dart';
import '../geocoding/geocoding_service.dart';
import 'location_source.dart';

class TrackingContext {
  const TrackingContext({
    required this.uid,
    required this.displayName,
    required this.sharingGroupIds,
    this.historyGroupIds = const <String>[],
    required this.placesByGroup,
    required this.lowBatteryAlertsEnabled,
    this.liveMode = false,
  });

  final String uid;
  final String displayName;

  final List<String> sharingGroupIds;

  /// Grupos em que o histórico é gravado: só os Plus ativos (o histórico é um
  /// recurso Plus). Nos demais a posição é compartilhada, mas nada fica guardado.
  final List<String> historyGroupIds;
  final Map<String, List<Place>> placesByGroup;
  final bool lowBatteryAlertsEnabled;

  /// Ativo enquanto outro membro seleciona esta pessoa no mapa (atualizações de 5 m / 2 s).
  final bool liveMode;
}

class LocationTracker extends ChangeNotifier {
  LocationTracker({
    required LocationSource source,
    required BatterySource battery,
    required GroupRepository groups,
    required HistoryRepository history,
    required EventRepository events,
    required PendingSyncRepository pending,
    required GeocodingService geocoding,
    Clock clock = const SystemClock(),
  })  : _source = source,
        _battery = battery,
        _groups = groups,
        _history = history,
        _events = events,
        _pending = pending,
        _geocoding = geocoding,
        _clock = clock;

  final LocationSource _source;
  final BatterySource _battery;
  final GroupRepository _groups;
  final HistoryRepository _history;
  final EventRepository _events;
  final PendingSyncRepository _pending;
  final GeocodingService _geocoding;
  final Clock _clock;

  /// Histórico é salvo ao atingir esta distância ou intervalo desde o último ponto (ver MECHANICS.md).
  static const double historyMinDistanceMeters = 50;
  static const Duration historyMinInterval = Duration(minutes: 5);
  static const double geocodeMinDistanceMeters = 75;
  static const Duration restartDelay = Duration(seconds: 15);

  /// No modo live, descarta picos de baixa precisão quando há um fix recente para evitar saltos do marcador.
  static const double maxLiveAccuracyMeters = 65;
  static const Duration liveSpikeWindow = Duration(seconds: 15);

  TrackingContext? _context;

  /// Recebe cada posição já processada (ex.: Modo Destino).
  Future<void> Function(LocationFix fix)? onFix;
  StreamSubscription<LocationFix>? _subscription;
  Timer? _restartTimer;
  final Map<String, GeofenceEngine> _geofences = <String, GeofenceEngine>{};
  LocationAccess _access = LocationAccess.denied;
  LocationTrackingMode _mode = LocationTrackingMode.standard;
  LocationFix? _lastFix;
  GeoCoordinate? _sinceAnchor;
  DateTime? _since;
  LocationPoint? _lastStored;
  GeoCoordinate? _lastGeocoded;
  String? _address;
  int? _lastBattery;
  int _sequence = 0;
  bool _processing = false;

  LocationAccess get access => _access;
  LocationTrackingMode get mode => _mode;
  LocationFix? get lastFix => _lastFix;
  bool get isTracking => _subscription != null;
  String? get lastAddress => _address;

  Future<LocationAccess> refreshAccess() async {
    _access = await _source.checkAccess();
    notifyListeners();
    if (_context != null &&
        (_access == LocationAccess.always || _access == LocationAccess.whileInUse)) {
      await _ensureRunning();
    }
    return _access;
  }

  Future<LocationAccess> requestAccess() async {
    _access = await _source.requestAccess();
    notifyListeners();
    if (_context != null) await _ensureRunning();
    return _access;
  }

  Future<void> openSettings() => _source.openSettings();

  Future<void> updateContext(TrackingContext? context) async {
    _context = context;
    if (context == null || context.sharingGroupIds.isEmpty) {
      await stop();
      return;
    }
    _geofences.removeWhere((String id, _) => !context.sharingGroupIds.contains(id));
    final LocationTrackingMode desired =
        context.liveMode ? LocationTrackingMode.live : LocationTrackingMode.standard;
    if (_subscription != null && desired != _mode) {
      await _switchMode(desired);
      return;
    }
    await _ensureRunning();
  }

  Future<void> _switchMode(LocationTrackingMode desired) async {
    _restartTimer?.cancel();
    await _subscription?.cancel();
    _subscription = null;
    _mode = desired;
    await _ensureRunning(fetchImmediate: desired == LocationTrackingMode.live);
  }

  Future<void> _ensureRunning({bool fetchImmediate = true}) async {
    if (_subscription != null) return;
    final TrackingContext? ctx = _context;
    if (ctx == null || ctx.sharingGroupIds.isEmpty) return;
    _access = await _source.checkAccess();
    notifyListeners();
    if (_access != LocationAccess.always && _access != LocationAccess.whileInUse) return;
    _mode = ctx.liveMode ? LocationTrackingMode.live : LocationTrackingMode.standard;
    unawaited(flushPending());
    _subscription = _source.fixes(mode: _mode).listen(
      (LocationFix fix) => unawaited(handleFix(fix)),
      onError: (Object e) {
        debugPrint('Location stream error: $e');
        _scheduleRestart();
      },
      onDone: _scheduleRestart,
    );
    notifyListeners();
    if (fetchImmediate) {
      final LocationFix? first = await _source.currentFix();
      if (first != null) await handleFix(first);
    }
  }

  void _scheduleRestart() {
    _subscription?.cancel();
    _subscription = null;
    _restartTimer?.cancel();
    _restartTimer = Timer(restartDelay, () => unawaited(_ensureRunning()));
    notifyListeners();
  }

  Future<void> stop() async {
    _restartTimer?.cancel();
    await _subscription?.cancel();
    _subscription = null;
    _mode = LocationTrackingMode.standard;
    _geofences.clear();
    notifyListeners();
  }

  /// Público para permitir que o self-test injete posições diretamente.
  Future<void> handleFix(LocationFix fix) async {
    final TrackingContext? ctx = _context;
    if (ctx == null || _processing) return;
    final LocationFix? prev = _lastFix;
    if (_mode == LocationTrackingMode.live &&
        prev != null &&
        fix.accuracyMeters > maxLiveAccuracyMeters &&
        fix.timestamp.difference(prev.timestamp) < liveSpikeWindow) {
      return;
    }
    _processing = true;
    try {
      _lastFix = fix;
      final BatteryReading battery = await _battery.read();
      _updateSince(fix);
      await _maybeGeocode(fix.coordinate);

      for (final String groupId in ctx.sharingGroupIds) {
        final List<Place> places = ctx.placesByGroup[groupId] ?? const <Place>[];
        final GeofenceEngine engine = _geofences.putIfAbsent(
          groupId,
          () => GeofenceEngine(transitionCooldown: const Duration(minutes: 2)),
        );
        final List<GeofenceTransition> transitions = engine.update(
          fix.coordinate,
          fix.accuracyMeters,
          places,
          now: fix.timestamp,
        );
        final Place? current = engine.currentPlace(places);
        final MemberLocation location = MemberLocation(
          coordinate: fix.coordinate,
          accuracyMeters: fix.accuracyMeters,
          speedMps: fix.speedMps,
          headingDegrees: fix.headingDegrees >= 0 ? fix.headingDegrees : null,
          timestamp: fix.timestamp,
          since: _since ?? fix.timestamp,
          batteryLevel: battery.level,
          isCharging: battery.isCharging,
          address: _address,
          placeId: current?.id,
          placeName: current?.name,
        );
        await _safe(() => _groups.publishLocation(groupId, ctx.uid, location));
        for (final GeofenceTransition t in transitions) {
          await _emit(groupId, ctx,
              t.type == GeofenceTransitionType.enter ? GroupEventType.arrival : GroupEventType.departure,
              place: t.place, coordinate: fix.coordinate);
        }
        if (ctx.lowBatteryAlertsEnabled && _crossedLowBattery(battery)) {
          await _emit(groupId, ctx, GroupEventType.lowBattery,
              coordinate: fix.coordinate, battery: battery.level);
        }
      }
      _lastBattery = battery.level;
      await _maybeStoreHistory(ctx, fix, battery.level);
      await _safe(() async => await onFix?.call(fix));
      notifyListeners();
    } finally {
      _processing = false;
    }
  }

  Future<bool> checkIn(String groupId) async {
    final TrackingContext? ctx = _context;
    if (ctx == null) return false;
    final LocationFix? fix = await _source.currentFix() ?? _lastFix;
    if (fix == null) return false;
    await _maybeGeocode(fix.coordinate, force: true);
    final List<Place> places = ctx.placesByGroup[groupId] ?? const <Place>[];
    final Place? place = places.where((Place p) => p.contains(fix.coordinate)).firstOrNull;
    await _emit(groupId, ctx, GroupEventType.checkIn, place: place, coordinate: fix.coordinate);
    return true;
  }

  /// Quanto tempo o histórico vale (e quanto um ponto pode esperar na fila):
  /// o servidor apaga o que passa disso, então enviá-lo seria inútil.
  static const Duration historyRetention = Duration(days: 30);

  Future<void> flushPending() async {
    final DateTime cutoff = _clock.now().subtract(historyRetention);
    final List<PendingPoint> all = _pending.pending();
    final List<PendingPoint> stale = all
        .where((PendingPoint p) => p.point.timestamp.isBefore(cutoff))
        .toList();
    if (stale.isNotEmpty) {
      await _pending.remove(stale.map((PendingPoint p) => p.key));
    }
    final List<PendingPoint> items = all
        .where((PendingPoint p) => !p.point.timestamp.isBefore(cutoff))
        .toList();
    if (items.isEmpty) return;
    final Map<(String, String), List<PendingPoint>> grouped = <(String, String), List<PendingPoint>>{};
    for (final PendingPoint p in items) {
      grouped.putIfAbsent((p.groupId, p.uid), () => <PendingPoint>[]).add(p);
    }
    for (final MapEntry<(String, String), List<PendingPoint>> group in grouped.entries) {
      try {
        await _history.appendPoints(
            group.key.$1, group.key.$2, group.value.map((PendingPoint p) => p.point).toList());
        await _pending.remove(group.value.map((PendingPoint p) => p.key));
      } on Object catch (e) {
        debugPrint('History upload deferred: $e');
      }
    }
  }

  void _updateSince(LocationFix fix) {
    final GeoCoordinate? anchor = _sinceAnchor;
    if (anchor == null || anchor.distanceTo(fix.coordinate) > MemberStatusRules.sameSpotMeters) {
      _sinceAnchor = fix.coordinate;
      _since = fix.timestamp;
    }
  }

  Future<void> _maybeGeocode(GeoCoordinate c, {bool force = false}) async {
    final GeoCoordinate? last = _lastGeocoded;
    if (!force && last != null && last.distanceTo(c) < geocodeMinDistanceMeters) return;
    _lastGeocoded = c;
    _address = await _geocoding.addressFor(c);
  }

  bool _crossedLowBattery(BatteryReading reading) =>
      !reading.isCharging &&
      MemberStatusRules.isLowBattery(reading.level) &&
      (_lastBattery == null || !MemberStatusRules.isLowBattery(_lastBattery));

  Future<void> _maybeStoreHistory(TrackingContext ctx, LocationFix fix, int? battery) async {
    final LocationPoint? last = _lastStored;
    if (last != null &&
        last.coordinate.distanceTo(fix.coordinate) < historyMinDistanceMeters &&
        fix.timestamp.difference(last.timestamp) < historyMinInterval) {
      return;
    }
    final LocationPoint point = LocationPoint(
      id: '${fix.timestamp.millisecondsSinceEpoch}_${_sequence++}',
      coordinate: fix.coordinate,
      accuracyMeters: fix.accuracyMeters,
      speedMps: fix.speedMps,
      timestamp: fix.timestamp,
      batteryLevel: battery,
      address: _address,
    );
    _lastStored = point;
    for (final String groupId in ctx.historyGroupIds) {
      await _pending.enqueue(PendingPoint(groupId: groupId, uid: ctx.uid, point: point));
    }
    await flushPending();
  }

  Future<void> _emit(
    String groupId,
    TrackingContext ctx,
    GroupEventType type, {
    Place? place,
    GeoCoordinate? coordinate,
    int? battery,
  }) =>
      _safe(() => _events.addEvent(GroupEvent(
            id: _events.newEventId(groupId),
            groupId: groupId,
            type: type,
            actorUid: ctx.uid,
            actorName: ctx.displayName,
            createdAt: _clock.now(),
            placeId: place?.id,
            placeName: place?.name,
            coordinate: coordinate,
            address: _address,
            batteryLevel: battery,
          )));

  Future<void> _safe(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (e) {
      debugPrint('Tracker write failed: $e');
    }
  }

  @override
  void dispose() {
    _restartTimer?.cancel();
    _subscription?.cancel();
    super.dispose();
  }
}
