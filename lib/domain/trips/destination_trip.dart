import '../../core/utils/geo.dart';
import '../../core/utils/map_reader.dart';

enum TripStatus { active, arrived, ended }

/// Sinais que o motor do Modo Destino devolve a cada posição.
enum TripSignal { departed, arrived, expired, stopped }

/// Uma viagem em Modo Destino: a pessoa escolhe um destino (lugar salvo ou novo)
/// e os grupos Plus escolhidos recebem avisos de saída, chegada e encerramento.
class DestinationTrip {
  const DestinationTrip({
    required this.id,
    required this.uid,
    required this.name,
    required this.destination,
    required this.groupIds,
    required this.startedAt,
    this.placeId,
    this.radiusMeters = 150,
    this.origin,
    this.departedAt,
    this.stopAnchor,
    this.stopSince,
    this.stopReported = false,
    this.status = TripStatus.active,
  });

  final String id;
  final String uid;

  /// Nome mostrado nos avisos (lugar salvo ou endereço digitado).
  final String name;
  final GeoCoordinate destination;
  final List<String> groupIds;
  final DateTime startedAt;
  final String? placeId;

  /// Distância do destino que conta como "chegou".
  final double radiusMeters;

  /// Primeira posição boa depois de iniciar: a saída só vale ao se afastar dela.
  final GeoCoordinate? origin;
  final DateTime? departedAt;

  /// Onde a pessoa parou durante a viagem e desde quando (alerta de parada longa).
  final GeoCoordinate? stopAnchor;
  final DateTime? stopSince;
  final bool stopReported;
  final TripStatus status;

  bool get isActive => status == TripStatus.active;
  bool get hasDeparted => departedAt != null;

  DestinationTrip copyWith({
    GeoCoordinate? origin,
    DateTime? departedAt,
    TripStatus? status,
    GeoCoordinate? stopAnchor,
    DateTime? stopSince,
    bool? stopReported,
    bool clearStop = false,
  }) => DestinationTrip(
    id: id,
    uid: uid,
    name: name,
    destination: destination,
    groupIds: groupIds,
    startedAt: startedAt,
    placeId: placeId,
    radiusMeters: radiusMeters,
    origin: origin ?? this.origin,
    departedAt: departedAt ?? this.departedAt,
    stopAnchor: clearStop ? null : stopAnchor ?? this.stopAnchor,
    stopSince: clearStop ? null : stopSince ?? this.stopSince,
    stopReported: clearStop ? false : stopReported ?? this.stopReported,
    status: status ?? this.status,
  );

  Map<String, dynamic> toMap() => <String, dynamic>{
    'id': id,
    'uid': uid,
    'name': name,
    'destination': destination.toMap(),
    'groupIds': groupIds,
    'startedAt': startedAt.millisecondsSinceEpoch,
    'placeId': placeId,
    'radius': radiusMeters,
    'origin': origin?.toMap(),
    'departedAt': departedAt?.millisecondsSinceEpoch,
    'stopAnchor': stopAnchor?.toMap(),
    'stopSince': stopSince?.millisecondsSinceEpoch,
    'stopReported': stopReported,
    'status': status.name,
  };

  static DestinationTrip? fromMap(Map<String, dynamic>? m) {
    if (m == null) return null;
    final Map<String, dynamic>? dest = m.mapOrNull('destination');
    if (dest == null) return null;
    final Map<String, dynamic>? origin = m.mapOrNull('origin');
    final int? departed = m.intOrNull('departedAt');
    final Map<String, dynamic>? anchor = m.mapOrNull('stopAnchor');
    final int? stopSince = m.intOrNull('stopSince');
    return DestinationTrip(
      id: m.str('id'),
      uid: m.str('uid'),
      name: m.str('name'),
      destination: GeoCoordinate.fromMap(dest),
      groupIds: m.strings('groupIds'),
      startedAt: m.time('startedAt'),
      placeId: m.strOrNull('placeId'),
      radiusMeters: m.dbl('radius'),
      origin: origin == null ? null : GeoCoordinate.fromMap(origin),
      departedAt: departed == null ? null : DateTime.fromMillisecondsSinceEpoch(departed),
      stopAnchor: anchor == null ? null : GeoCoordinate.fromMap(anchor),
      stopSince: stopSince == null ? null : DateTime.fromMillisecondsSinceEpoch(stopSince),
      stopReported: m['stopReported'] == true,
      status: TripStatus.values.firstWhere(
        (TripStatus s) => s.name == m.strOrNull('status'),
        orElse: () => TripStatus.ended,
      ),
    );
  }
}

class TripStep {
  const TripStep(this.trip, [this.signals = const <TripSignal>[]]);

  final DestinationTrip trip;
  final List<TripSignal> signals;
}

/// Decide, a cada posição, se a pessoa saiu, chegou ou se a viagem expirou.
/// Parâmetros configuráveis (spec: limites não validados). Nunca promete
/// precisão: posições imprecisas são ignoradas em vez de gerar alerta falso, e
/// "chegou" só vale depois de "saiu".
class DestinationTripEngine {
  const DestinationTripEngine({
    this.departMeters = 200,
    this.maxAccuracyMeters = 100,
    this.maxDuration = const Duration(hours: 12),
    this.stopRadiusMeters = 100,
    this.stopAfter = const Duration(minutes: 30),
  });

  /// Quanto a pessoa precisa se afastar da origem para contar como "saiu".
  final double departMeters;
  final double maxAccuracyMeters;

  /// Depois disso a viagem se encerra sozinha (ninguém fica "em viagem" para sempre).
  final Duration maxDuration;

  /// Parada longa: ficar dentro de [stopRadiusMeters] por [stopAfter], no
  /// meio da viagem. É só um aviso neutro ("parou há um tempo"): nunca se
  /// afirma que algo deu errado.
  final double stopRadiusMeters;
  final Duration stopAfter;

  TripStep update(
    DestinationTrip trip,
    GeoCoordinate position,
    double accuracyMeters,
    DateTime now,
  ) {
    if (!trip.isActive) return TripStep(trip);
    if (now.difference(trip.startedAt) >= maxDuration) {
      return TripStep(
        trip.copyWith(status: TripStatus.ended),
        const <TripSignal>[TripSignal.expired],
      );
    }
    if (accuracyMeters > maxAccuracyMeters) return TripStep(trip);

    DestinationTrip next = trip;
    final List<TripSignal> signals = <TripSignal>[];
    final GeoCoordinate? origin = trip.origin;
    if (origin == null) {
      next = next.copyWith(origin: position);
    } else if (!trip.hasDeparted && origin.distanceTo(position) >= departMeters) {
      next = next.copyWith(departedAt: now);
      signals.add(TripSignal.departed);
    }
    if (next.hasDeparted && position.distanceTo(trip.destination) <= trip.radiusMeters) {
      next = next.copyWith(status: TripStatus.arrived, clearStop: true);
      signals.add(TripSignal.arrived);
    } else if (next.hasDeparted) {
      final GeoCoordinate? anchor = next.stopAnchor;
      if (anchor == null || anchor.distanceTo(position) > stopRadiusMeters) {
        next = next.copyWith(clearStop: true).copyWith(stopAnchor: position, stopSince: now);
      } else if (!next.stopReported &&
          next.stopSince != null &&
          now.difference(next.stopSince!) >= stopAfter) {
        next = next.copyWith(stopReported: true);
        signals.add(TripSignal.stopped);
      }
    }
    return TripStep(next, signals);
  }
}
