import '../../data/models/place.dart';
import 'history_timeline.dart';

/// Um lugar salvo visitado no período.
class VisitedPlace {
  const VisitedPlace(this.place, this.visits, this.totalTime);

  final Place place;
  final int visits;
  final Duration totalTime;
}

/// Resumo de deslocamento de um período (spec: distância, tempo, lugares
/// visitados). É calculado só com o que foi registrado: onde o aparelho ficou
/// sem sinal ou sem registro, o relatório simplesmente não conta.
class TravelReport {
  const TravelReport({
    required this.distanceMeters,
    required this.movingTime,
    required this.stillTime,
    required this.trips,
    required this.topSpeedMps,
    required this.places,
    required this.otherStops,
  });

  static const TravelReport empty = TravelReport(
    distanceMeters: 0,
    movingTime: Duration.zero,
    stillTime: Duration.zero,
    trips: 0,
    topSpeedMps: 0,
    places: <VisitedPlace>[],
    otherStops: 0,
  );

  final double distanceMeters;

  /// Soma dos trechos em deslocamento.
  final Duration movingTime;

  /// Soma das paradas (lugares salvos e outros).
  final Duration stillTime;
  final int trips;
  final double topSpeedMps;

  /// Lugares salvos visitados, do mais demorado para o menos.
  final List<VisitedPlace> places;

  /// Paradas fora de qualquer lugar salvo.
  final int otherStops;

  bool get isEmpty => trips == 0 && places.isEmpty && otherStops == 0;
}

class TravelReportBuilder {
  const TravelReportBuilder();

  TravelReport build(Iterable<TimelineEntry> entries) {
    double distance = 0;
    double top = 0;
    int trips = 0;
    int other = 0;
    Duration moving = Duration.zero;
    Duration still = Duration.zero;
    final Map<String, (Place, int, Duration)> byPlace =
        <String, (Place, int, Duration)>{};
    for (final TimelineEntry e in entries) {
      final Duration span = e.end.difference(e.start);
      switch (e) {
        case TimelineTrip():
          trips++;
          distance += e.distanceMeters;
          moving += span;
          if (e.topSpeedMps > top) top = e.topSpeedMps;
        case TimelineStay():
          still += span;
          final Place? p = e.place;
          if (p == null) {
            other++;
          } else {
            final (Place, int, Duration)? prev = byPlace[p.id];
            byPlace[p.id] = (p, (prev?.$2 ?? 0) + 1, (prev?.$3 ?? Duration.zero) + span);
          }
      }
    }
    final List<VisitedPlace> places = <VisitedPlace>[
      for (final (Place, int, Duration) v in byPlace.values) VisitedPlace(v.$1, v.$2, v.$3),
    ]..sort((VisitedPlace a, VisitedPlace b) => b.totalTime.compareTo(a.totalTime));
    return TravelReport(
      distanceMeters: distance,
      movingTime: moving,
      stillTime: still,
      trips: trips,
      topSpeedMps: top,
      places: places,
      otherStops: other,
    );
  }
}
