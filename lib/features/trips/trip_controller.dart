import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/errors/app_exception.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/geo.dart';
import '../../data/models/group.dart';
import '../../data/models/group_event.dart';
import '../../data/repositories/cache_repository.dart';
import '../../data/repositories/event_repository.dart';
import '../../domain/trips/destination_trip.dart';
import '../../services/location/location_source.dart';
import '../groups/group_controller.dart';

/// Modo Destino (Plus): a pessoa escolhe um destino e os grupos Plus escolhidos
/// recebem avisos de saída, chegada e encerramento. Só há aviso de chegada/saída
/// por inferência de posição; nunca se afirma emergência (spec, seção 8).
///
/// A viagem fica só neste aparelho (não é um dado do grupo), e os avisos usam os
/// mesmos eventos do grupo que o resto do app.
class TripController extends ChangeNotifier {
  TripController({
    required GroupController groups,
    required CacheRepository cache,
    required EventRepository events,
    DestinationTripEngine engine = const DestinationTripEngine(),
    Clock clock = const SystemClock(),
  }) : _groups = groups,
       _cache = cache,
       _events = events,
       _engine = engine,
       _clock = clock;

  final GroupController _groups;
  final CacheRepository _cache;
  final EventRepository _events;
  final DestinationTripEngine _engine;
  final Clock _clock;

  DestinationTrip? _active;
  String? _uid;
  bool _busy = false;

  DestinationTrip? get active => _active;

  /// Grupos em que a pessoa pode avisar: Plus em dia e com o compartilhamento ligado
  /// (sem ele o rastreador não roda e ninguém seria avisado de nada).
  List<Group> get eligibleGroups => <Group>[
    for (final Group g in _groups.groups)
      if (_groups.isPlusActive(g.id) && _groups.sharingIn(g.id)) g,
  ];

  /// Liga a viagem à pessoa logada (restaura a que estava em andamento).
  void bind(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    _active = uid == null
        ? null
        : DestinationTrip.fromMap(_cache.activeTrip(uid));
    if (_active != null && !_active!.isActive) _active = null;
    _rearm();
    notifyListeners();
  }

  Future<DestinationTrip> start({
    required String name,
    required GeoCoordinate destination,
    required Set<String> groupIds,
    String? placeId,
    Duration? expectedIn,
  }) async {
    final String? uid = _uid;
    if (uid == null) throw const AppException(AppErrorCode.permissionDenied);
    final Set<String> allowed = eligibleGroups.map((Group g) => g.id).toSet();
    final List<String> chosen = groupIds.where(allowed.contains).toList();
    if (chosen.isEmpty) {
      throw AppException(
        groupIds.isEmpty || _groups.groups.any((Group g) => groupIds.contains(g.id) && !_groups.isPlusActive(g.id))
            ? AppErrorCode.permissionDenied
            : AppErrorCode.tripNeedsSharing,
      );
    }
    if (_active != null) await end();
    final DestinationTrip trip = DestinationTrip(
      id: _events.newEventId(chosen.first),
      uid: uid,
      name: name.trim(),
      destination: destination,
      groupIds: chosen,
      startedAt: _clock.now(),
      placeId: placeId,
      expectedArrival: expectedIn == null ? null : _clock.now().add(expectedIn),
    );
    await _set(trip);
    return trip;
  }

  /// Encerra a viagem e avisa os grupos (a menos que já tenha chegado).
  Future<void> end() async {
    final DestinationTrip? trip = _active;
    if (trip == null) return;
    await _set(null);
    await _emit(trip, GroupEventType.destinationEnded);
  }

  /// Chamado pelo rastreador a cada posição.
  Future<void> onFix(LocationFix fix) async {
    final DestinationTrip? trip = _active;
    if (trip == null || _busy) return;
    _busy = true;
    try {
      final TripStep step = _engine.update(
        trip,
        fix.coordinate,
        fix.accuracyMeters,
        fix.timestamp,
      );
      if (identical(step.trip, trip) && step.signals.isEmpty) return;
      if (step.signals.isEmpty && !_changed(trip, step.trip)) return;
      // Persiste antes de avisar: um aviso repetido é pior que um perdido.
      await _set(step.trip.isActive ? step.trip : null);
      for (final TripSignal s in step.signals) {
        await _emit(
          trip,
          switch (s) {
            TripSignal.departed => GroupEventType.destinationDeparted,
            TripSignal.arrived => GroupEventType.destinationArrived,
            TripSignal.expired => GroupEventType.destinationEnded,
            TripSignal.stopped => GroupEventType.destinationStopped,
            TripSignal.delayed => GroupEventType.destinationDelayed,
          },
          at: fix.coordinate,
        );
      }
    } finally {
      _busy = false;
    }
  }

  /// Só grava no aparelho quando o estado da viagem de fato mudou (a posição
  /// chega o tempo todo; a maioria não muda nada).
  bool _changed(DestinationTrip a, DestinationTrip b) =>
      a.origin != b.origin ||
      a.departedAt != b.departedAt ||
      a.stopAnchor != b.stopAnchor ||
      a.stopSince != b.stopSince ||
      a.stopReported != b.stopReported ||
      a.delayReported != b.delayReported ||
      a.status != b.status;

  Future<void> _set(DestinationTrip? trip) async {
    _active = trip;
    final String? uid = _uid;
    if (uid != null) await _cache.saveActiveTrip(uid, trip?.toMap());
    _rearm();
    notifyListeners();
  }

  Timer? _delayTimer;

  /// Um único temporizador, só enquanto há viagem com previsão ainda não vencida.
  void _rearm() {
    _delayTimer?.cancel();
    _delayTimer = null;
    final DestinationTrip? t = _active;
    final DateTime? due = t?.expectedArrival;
    if (t == null || due == null || t.delayReported || !t.isActive) return;
    final Duration wait = due.difference(_clock.now());
    _delayTimer = Timer(wait.isNegative ? Duration.zero : wait + const Duration(seconds: 1), () => unawaited(_onDelayTimer()));
  }

  Future<void> _onDelayTimer() async {
    final DestinationTrip? trip = _active;
    if (trip == null || _busy) return;
    final TripStep step = _engine.tick(trip, _clock.now());
    if (step.signals.isEmpty) return;
    _busy = true;
    try {
      await _set(step.trip);
      await _emit(trip, GroupEventType.destinationDelayed);
    } finally {
      _busy = false;
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    super.dispose();
  }

  Future<void> _emit(
    DestinationTrip trip,
    GroupEventType type, {
    GeoCoordinate? at,
  }) async {
    final String name = _groups.user?.firstName ?? '';
    for (final String groupId in trip.groupIds) {
      try {
        await _events.addEvent(
          GroupEvent(
            id: _events.newEventId(groupId),
            groupId: groupId,
            type: type,
            actorUid: trip.uid,
            actorName: name,
            createdAt: _clock.now(),
            placeId: trip.placeId,
            placeName: trip.name,
            // Só o nome do destino (escolhido pela pessoa) segue no aviso;
            // nunca coordenadas, que continuam sob as regras de privacidade.
          ),
        );
      } on Object catch (e) {
        debugPrint('Trip event failed: $e');
      }
    }
  }
}
