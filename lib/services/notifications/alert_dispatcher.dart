import 'dart:async';

import '../../data/models/app_settings.dart';
import '../../data/models/circle_event.dart';
import '../../data/models/place_alert.dart';
import '../../data/repositories/event_repository.dart';
import '../../data/repositories/place_repository.dart';
import 'notification_service.dart';

/// Translated notification texts (supplied by the presentation layer so this
/// service stays free of UI code).
abstract interface class AlertTexts {
  String arrivedTitle(String name, String place);
  String leftTitle(String name, String place);
  String checkInTitle(String name);
  String checkInBody(String? address);
  String sosTitle(String name);
  String sosBody(String? address);
  String sosCancelledTitle(String name);
  String lowBatteryTitle(String name);
  String lowBatteryBody(int level);
  String joinedTitle(String name, String circle);
  String circleBody(String circle);
}

/// Watches circle events while the app runs (foreground, or background on
/// Android through the location foreground service) and shows a local
/// notification when this person subscribed to that kind of event.
class AlertDispatcher {
  AlertDispatcher({
    required EventRepository events,
    required PlaceRepository places,
    required NotificationService notifications,
    required AlertTexts Function() texts,
    required AppSettings Function() settings,
    DateTime Function()? now,
  })  : _events = events,
        _places = places,
        _notifications = notifications,
        _texts = texts,
        _settings = settings,
        _now = now ?? DateTime.now;

  final EventRepository _events;
  final PlaceRepository _places;
  final NotificationService _notifications;
  final AlertTexts Function() _texts;
  final AppSettings Function() _settings;
  final DateTime Function() _now;

  final Map<String, StreamSubscription<List<CircleEvent>>> _eventSubs =
      <String, StreamSubscription<List<CircleEvent>>>{};
  final Map<String, StreamSubscription<List<PlaceAlert>>> _alertSubs =
      <String, StreamSubscription<List<PlaceAlert>>>{};
  final Map<String, List<PlaceAlert>> _alerts = <String, List<PlaceAlert>>{};
  final Map<String, String> _circleNames = <String, String>{};
  final Set<String> _seen = <String>{};
  String? _uid;
  DateTime? _since;

  /// Number of notifications shown since start (used by the self-test).
  int delivered = 0;

  void update({required String? uid, required Map<String, String> circles}) {
    if (uid != _uid) {
      stop();
      _uid = uid;
      _since = _now();
    }
    if (uid == null) return;
    _circleNames
      ..clear()
      ..addAll(circles);
    for (final String id in _eventSubs.keys.toList()) {
      if (!circles.containsKey(id)) {
        _eventSubs.remove(id)?.cancel();
        _alertSubs.remove(id)?.cancel();
        _alerts.remove(id);
      }
    }
    for (final String circleId in circles.keys) {
      _alertSubs.putIfAbsent(
        circleId,
        () => _places.watchAlerts(circleId).listen((List<PlaceAlert> a) => _alerts[circleId] = a),
      );
      _eventSubs.putIfAbsent(
        circleId,
        () => _events.watchEvents(circleId, _since!).listen(_onEvents),
      );
    }
  }

  void _onEvents(List<CircleEvent> events) {
    for (final CircleEvent e in events.reversed) {
      if (!_seen.add(e.id)) continue;
      if (e.actorUid == _uid) continue;
      unawaited(_dispatch(e));
    }
  }

  Future<void> _dispatch(CircleEvent e) async {
    final AlertTexts t = _texts();
    final AppSettings settings = _settings();
    final String circle = _circleNames[e.circleId] ?? '';
    final (NotificationChannel, String, String)? n = switch (e.type) {
      CircleEventType.arrival when _subscribed(e, arrive: true) =>
        (NotificationChannel.placeAlerts, t.arrivedTitle(e.actorName, e.placeName ?? ''), t.circleBody(circle)),
      CircleEventType.departure when _subscribed(e, arrive: false) =>
        (NotificationChannel.placeAlerts, t.leftTitle(e.actorName, e.placeName ?? ''), t.circleBody(circle)),
      CircleEventType.checkIn when settings.checkInNotificationsEnabled =>
        (NotificationChannel.checkIns, t.checkInTitle(e.actorName), t.checkInBody(e.placeName ?? e.address)),
      CircleEventType.sos when settings.sosNotificationsEnabled =>
        (NotificationChannel.safety, t.sosTitle(e.actorName), t.sosBody(e.address)),
      CircleEventType.sosCancelled when settings.sosNotificationsEnabled =>
        (NotificationChannel.safety, t.sosCancelledTitle(e.actorName), t.circleBody(circle)),
      CircleEventType.lowBattery when settings.lowBatteryAlertsEnabled =>
        (NotificationChannel.battery, t.lowBatteryTitle(e.actorName), t.lowBatteryBody(e.batteryLevel ?? 0)),
      CircleEventType.memberJoined =>
        (NotificationChannel.checkIns, t.joinedTitle(e.actorName, circle), t.circleBody(circle)),
      _ => null,
    };
    if (n == null) return;
    delivered++;
    await _notifications.show(channel: n.$1, title: n.$2, body: n.$3);
  }

  bool _subscribed(CircleEvent e, {required bool arrive}) {
    final List<PlaceAlert> alerts = _alerts[e.circleId] ?? const <PlaceAlert>[];
    return alerts.any((PlaceAlert a) =>
        a.subscriberUid == _uid &&
        a.memberUid == e.actorUid &&
        a.placeId == e.placeId &&
        (arrive ? a.onArrive : a.onLeave));
  }

  void stop() {
    for (final StreamSubscription<dynamic> s in <StreamSubscription<dynamic>>[
      ..._eventSubs.values,
      ..._alertSubs.values,
    ]) {
      s.cancel();
    }
    _eventSubs.clear();
    _alertSubs.clear();
    _alerts.clear();
    _seen.clear();
  }
}
