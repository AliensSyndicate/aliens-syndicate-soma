import 'dart:async';

import '../../data/models/app_settings.dart';
import '../../data/models/group_event.dart';
import '../../data/models/place_alert.dart';
import '../../data/repositories/event_repository.dart';
import '../../data/repositories/place_repository.dart';
import 'notification_service.dart';

/// Textos traduzidos fornecidos pela camada de apresentação para manter o serviço sem dependências de UI.
abstract interface class AlertTexts {
  String arrivedTitle(String name, String place);
  String leftTitle(String name, String place);
  String checkInTitle(String name);
  String checkInBody(String? address);
  String lowBatteryTitle(String name);
  String lowBatteryBody(int level);
  String joinedTitle(String name, String group);
  String groupBody(String group);
  String destDepartedTitle(String name, String place);
  String destArrivedTitle(String name, String place);
  String destEndedTitle(String name, String place);
  String destStoppedTitle(String name, String place);
  String destDelayedTitle(String name, String place);
}

/// Monitora eventos do círculo (em primeiro plano, ou em segundo plano no Android
/// via foreground service de localização) e exibe notificações locais conforme as assinaturas.
class AlertDispatcher {
  AlertDispatcher({
    required EventRepository events,
    required PlaceRepository places,
    required NotificationService notifications,
    required AlertTexts Function() texts,
    required AppSettings Function() settings,
    DateTime Function()? now,
    void Function()? onDelivered,
  })  : _events = events,
        _places = places,
        _notifications = notifications,
        _texts = texts,
        _settings = settings,
        _now = now ?? DateTime.now,
        _onDelivered = onDelivered;

  final EventRepository _events;
  final PlaceRepository _places;
  final NotificationService _notifications;
  final AlertTexts Function() _texts;
  final AppSettings Function() _settings;
  final DateTime Function() _now;
  final void Function()? _onDelivered;

  final Map<String, StreamSubscription<List<GroupEvent>>> _eventSubs =
      <String, StreamSubscription<List<GroupEvent>>>{};
  final Map<String, StreamSubscription<List<PlaceAlert>>> _alertSubs =
      <String, StreamSubscription<List<PlaceAlert>>>{};
  final Map<String, List<PlaceAlert>> _alerts = <String, List<PlaceAlert>>{};
  final Map<String, String> _groupNames = <String, String>{};
  final Set<String> _seen = <String>{};
  String? _uid;
  DateTime? _since;

  /// Quantidade de notificações exibidas desde o início (usado pelo self-test).
  int delivered = 0;

  void update({required String? uid, required Map<String, String> groups}) {
    if (uid != _uid) {
      stop();
      _uid = uid;
      _since = _now();
    }
    if (uid == null) return;
    _groupNames
      ..clear()
      ..addAll(groups);
    for (final String id in _eventSubs.keys.toList()) {
      if (!groups.containsKey(id)) {
        _eventSubs.remove(id)?.cancel();
        _alertSubs.remove(id)?.cancel();
        _alerts.remove(id);
      }
    }
    for (final String groupId in groups.keys) {
      _alertSubs.putIfAbsent(
        groupId,
        () => _places.watchAlerts(groupId).listen((List<PlaceAlert> a) => _alerts[groupId] = a),
      );
      _eventSubs.putIfAbsent(
        groupId,
        () => _events.watchEvents(groupId, _since!).listen(_onEvents),
      );
    }
  }

  void _onEvents(List<GroupEvent> events) {
    for (final GroupEvent e in events.reversed) {
      if (!_seen.add(e.id)) continue;
      if (e.actorUid == _uid) continue;
      unawaited(_dispatch(e));
    }
  }

  Future<void> _dispatch(GroupEvent e) async {
    final AlertTexts t = _texts();
    final AppSettings settings = _settings();
    final String group = _groupNames[e.groupId] ?? '';
    final (NotificationChannel, String, String)? n = switch (e.type) {
      GroupEventType.arrival when _subscribed(e, arrive: true) =>
        (NotificationChannel.placeAlerts, t.arrivedTitle(e.actorName, e.placeName ?? ''), t.groupBody(group)),
      GroupEventType.departure when _subscribed(e, arrive: false) =>
        (NotificationChannel.placeAlerts, t.leftTitle(e.actorName, e.placeName ?? ''), t.groupBody(group)),
      GroupEventType.checkIn when settings.checkInNotificationsEnabled =>
        (NotificationChannel.checkIns, t.checkInTitle(e.actorName), t.checkInBody(e.placeName ?? e.address)),
      GroupEventType.lowBattery when settings.lowBatteryAlertsEnabled =>
        (NotificationChannel.battery, t.lowBatteryTitle(e.actorName), t.lowBatteryBody(e.batteryLevel ?? 0)),
      GroupEventType.destinationDeparted =>
        (NotificationChannel.placeAlerts, t.destDepartedTitle(e.actorName, e.placeName ?? ''), t.groupBody(group)),
      GroupEventType.destinationArrived =>
        (NotificationChannel.placeAlerts, t.destArrivedTitle(e.actorName, e.placeName ?? ''), t.groupBody(group)),
      GroupEventType.destinationEnded =>
        (NotificationChannel.placeAlerts, t.destEndedTitle(e.actorName, e.placeName ?? ''), t.groupBody(group)),
      GroupEventType.destinationStopped =>
        (NotificationChannel.placeAlerts, t.destStoppedTitle(e.actorName, e.placeName ?? ''), t.groupBody(group)),
      GroupEventType.destinationDelayed =>
        (NotificationChannel.placeAlerts, t.destDelayedTitle(e.actorName, e.placeName ?? ''), t.groupBody(group)),
      GroupEventType.memberJoined =>
        (NotificationChannel.checkIns, t.joinedTitle(e.actorName, group), t.groupBody(group)),
      _ => null,
    };
    if (n == null) return;
    delivered++;
    _onDelivered?.call();
    // `tag` = id do evento: o push do servidor para o mesmo evento substitui, não duplica.
    await _notifications.show(channel: n.$1, title: n.$2, body: n.$3, tag: e.id);
  }

  bool _subscribed(GroupEvent e, {required bool arrive}) {
    final List<PlaceAlert> alerts = _alerts[e.groupId] ?? const <PlaceAlert>[];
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
