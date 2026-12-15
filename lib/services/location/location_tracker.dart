import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/utils/clock.dart';
import '../../core/utils/geo.dart';
import '../../data/models/circle_event.dart';
import '../../data/models/location_point.dart';
import '../../data/models/member_location.dart';
import '../../data/models/place.dart';
import '../../data/repositories/circle_repository.dart';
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
    required this.sharingCircleIds,
    required this.placesByCircle,
    required this.lowBatteryAlertsEnabled,
    this.liveMode = false,
  });

  final String uid;
  final String displayName;

  final List<String> sharingCircleIds;
  final Map<String, List<Place>> placesByCircle;
  final bool lowBatteryAlertsEnabled;

  /// Ativo enquanto outro membro seleciona esta pessoa no mapa (atualizações de 5 m / 2 s).
  final bool liveMode;
}

class LocationTracker extends ChangeNotifier {
  LocationTracker({
    required LocationSource source,
    required BatterySource battery,
    required CircleRepository circles,
    required HistoryRepository history,
    required EventRepository events,
    required PendingSyncRepository pending,
    required GeocodingService geocoding,
    Clock clock = const SystemClock(),
  })  : _source = source,
        _battery = battery,
        _circles = circles,
        _history = history,
        _events = events,
        _pending = pending,
        _geocoding = geocoding,
        _clock = clock;

  final LocationSource _source;
  final BatterySource _battery;
  final CircleRepository _circles;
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
    if (context == null || context.sharingCircleIds.isEmpty) {
      await stop();
      return;
    }
    _geofences.removeWhere((String id, _) => !context.sharingCircleIds.contains(id));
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
    if (ctx == null || ctx.sharingCircleIds.isEmpty) return;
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

      for (final String circleId in ctx.sharingCircleIds) {
        final List<Place> places = ctx.placesByCircle[circleId] ?? const <Place>[];
        final GeofenceEngine engine = _geofences.putIfAbsent(
          circleId,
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
        await _safe(() => _circles.publishLocation(circleId, ctx.uid, location));
        for (final GeofenceTransition t in transitions) {
          await _emit(circleId, ctx,
              t.type == GeofenceTransitionType.enter ? CircleEventType.arrival : CircleEventType.departure,
              place: t.place, coordinate: fix.coordinate);
        }
        if (ctx.lowBatteryAlertsEnabled && _crossedLowBattery(battery)) {
          await _emit(circleId, ctx, CircleEventType.lowBattery,
              coordinate: fix.coordinate, battery: battery.level);
        }
      }
      _lastBattery = battery.level;
      await _maybeStoreHistory(ctx, fix, battery.level);
      notifyListeners();
    } finally {
      _processing = false;
    }
  }

  Future<bool> checkIn(String circleId) async {
    final TrackingContext? ctx = _context;
    if (ctx == null) return false;
    final LocationFix? fix = await _source.currentFix() ?? _lastFix;
    if (fix == null) return false;
    await _maybeGeocode(fix.coordinate, force: true);
    final List<Place> places = ctx.placesByCircle[circleId] ?? const <Place>[];
    final Place? place = places.where((Place p) => p.contains(fix.coordinate)).firstOrNull;
    await _emit(circleId, ctx, CircleEventType.checkIn, place: place, coordinate: fix.coordinate);
    return true;
  }

  Future<void> flushPending() async {
    final List<PendingPoint> items = _pending.pending();
    if (items.isEmpty) return;
    final Map<(String, String), List<PendingPoint>> grouped = <(String, String), List<PendingPoint>>{};
    for (final PendingPoint p in items) {
      grouped.putIfAbsent((p.circleId, p.uid), () => <PendingPoint>[]).add(p);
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
    for (final String circleId in ctx.sharingCircleIds) {
      await _pending.enqueue(PendingPoint(circleId: circleId, uid: ctx.uid, point: point));
    }
    await flushPending();
  }

  Future<void> _emit(
    String circleId,
    TrackingContext ctx,
    CircleEventType type, {
    Place? place,
    GeoCoordinate? coordinate,
    int? battery,
  }) =>
      _safe(() => _events.addEvent(CircleEvent(
            id: _events.newEventId(circleId),
            circleId: circleId,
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
