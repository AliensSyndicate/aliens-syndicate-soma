import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/utils/clock.dart';
import '../../core/utils/geo.dart';
import '../../data/models/circle_event.dart';
import '../../data/models/drive.dart';
import '../../data/models/location_point.dart';
import '../../data/models/member_location.dart';
import '../../data/models/place.dart';
import '../../data/repositories/circle_repository.dart';
import '../../data/repositories/event_repository.dart';
import '../../data/repositories/history_repository.dart';
import '../../data/repositories/pending_sync_repository.dart';
import '../../domain/driving/drive_detector.dart';
import '../../domain/geofence/geofence_engine.dart';
import '../../domain/presence/member_status.dart';
import '../device/battery_source.dart';
import '../geocoding/geocoding_service.dart';
import 'location_source.dart';

/// What the tracker needs to know about the signed-in person.
class TrackingContext {
  const TrackingContext({
    required this.uid,
    required this.displayName,
    required this.sharingCircleIds,
    required this.placesByCircle,
    required this.driveDetectionEnabled,
    required this.lowBatteryAlertsEnabled,
  });

  final String uid;
  final String displayName;

  /// Circles where this person currently shares their location.
  final List<String> sharingCircleIds;
  final Map<String, List<Place>> placesByCircle;
  final bool driveDetectionEnabled;
  final bool lowBatteryAlertsEnabled;
}

/// Turns device fixes into published locations, history, place events,
/// drives and low-battery alerts.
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

  /// History is stored when the member moved this far or this much time
  /// passed since the previous stored point (estimated, see MECHANICS.md).
  static const double historyMinDistanceMeters = 50;
  static const Duration historyMinInterval = Duration(minutes: 5);
  static const double geocodeMinDistanceMeters = 75;
  static const Duration restartDelay = Duration(seconds: 15);

  TrackingContext? _context;
  StreamSubscription<LocationFix>? _subscription;
  Timer? _restartTimer;
  final Map<String, GeofenceEngine> _geofences = <String, GeofenceEngine>{};
  final DriveDetector _drives = DriveDetector();
  LocationAccess _access = LocationAccess.denied;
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
  LocationFix? get lastFix => _lastFix;
  bool get isTracking => _subscription != null;
  bool get isDriving => _drives.isDriving;
  String? get lastAddress => _address;

  Future<LocationAccess> refreshAccess() async {
    _access = await _source.checkAccess();
    notifyListeners();
    return _access;
  }

  Future<LocationAccess> requestAccess() async {
    _access = await _source.requestAccess();
    notifyListeners();
    if (_context != null) await _ensureRunning();
    return _access;
  }

  Future<void> openSettings() => _source.openSettings();

  /// Updates who is tracked and where; starts or stops the stream as needed.
  Future<void> updateContext(TrackingContext? context) async {
    _context = context;
    if (context == null) {
      await stop();
      return;
    }
    _geofences.removeWhere((String id, _) => !context.sharingCircleIds.contains(id));
    await _ensureRunning();
  }

  Future<void> _ensureRunning() async {
    if (_subscription != null) return;
    final TrackingContext? ctx = _context;
    if (ctx == null || ctx.sharingCircleIds.isEmpty) return;
    _access = await _source.checkAccess();
    notifyListeners();
    if (_access != LocationAccess.always && _access != LocationAccess.whileInUse) return;
    unawaited(flushPending());
    _subscription = _source.fixes().listen(
      (LocationFix fix) => unawaited(handleFix(fix)),
      onError: (Object e) {
        debugPrint('Location stream error: $e');
        _scheduleRestart();
      },
      onDone: _scheduleRestart,
    );
    final LocationFix? first = await _source.currentFix();
    if (first != null) await handleFix(first);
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
    _geofences.clear();
    notifyListeners();
  }

  /// Processes one fix. Public so the self-test can feed fixes directly.
  Future<void> handleFix(LocationFix fix) async {
    final TrackingContext? ctx = _context;
    if (ctx == null || _processing) return;
    _processing = true;
    try {
      _lastFix = fix;
      final BatteryReading battery = await _battery.read();
      _updateSince(fix);
      await _maybeGeocode(fix.coordinate);
      final DetectedDrive? finishedDrive = ctx.driveDetectionEnabled
          ? _drives.add(MotionSample(fix.coordinate, fix.speedMps, fix.timestamp))
          : null;

      for (final String circleId in ctx.sharingCircleIds) {
        final List<Place> places = ctx.placesByCircle[circleId] ?? const <Place>[];
        final GeofenceEngine engine = _geofences.putIfAbsent(circleId, GeofenceEngine.new);
        final List<GeofenceTransition> transitions =
            engine.update(fix.coordinate, fix.accuracyMeters, places);
        final Place? current = engine.currentPlace(places);
        final MemberLocation location = MemberLocation(
          coordinate: fix.coordinate,
          accuracyMeters: fix.accuracyMeters,
          speedMps: fix.speedMps,
          timestamp: fix.timestamp,
          since: _since ?? fix.timestamp,
          batteryLevel: battery.level,
          isCharging: battery.isCharging,
          address: _address,
          placeId: current?.id,
          placeName: current?.name,
          isDriving: _drives.isDriving,
        );
        await _safe(() => _circles.publishLocation(circleId, ctx.uid, location));
        for (final GeofenceTransition t in transitions) {
          await _emit(circleId, ctx,
              t.type == GeofenceTransitionType.enter ? CircleEventType.arrival : CircleEventType.departure,
              place: t.place, coordinate: fix.coordinate);
        }
        if (finishedDrive != null) {
          await _safe(() => _history.saveDrive(circleId, _toDrive(ctx.uid, finishedDrive)));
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

  /// Shares the current location as a check-in with [circleId].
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

  /// Sends an SOS (or its cancellation) to every circle the person is in.
  Future<GeoCoordinate?> sendSos(List<String> circleIds, {bool cancel = false}) async {
    final TrackingContext? ctx = _context;
    if (ctx == null) return null;
    final LocationFix? fix = _lastFix ?? await _source.currentFix();
    for (final String circleId in circleIds) {
      await _emit(circleId, ctx, cancel ? CircleEventType.sosCancelled : CircleEventType.sos,
          coordinate: fix?.coordinate);
    }
    return fix?.coordinate;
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

  Drive _toDrive(String uid, DetectedDrive d) => Drive(
        id: '${d.startedAt.millisecondsSinceEpoch}',
        uid: uid,
        startedAt: d.startedAt,
        endedAt: d.endedAt,
        distanceMeters: d.distanceMeters,
        topSpeedMps: d.topSpeedMps,
        start: d.start,
        end: d.end,
      );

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
