import '../../core/utils/geo.dart';
import '../../data/models/location_point.dart';
import '../../data/models/place.dart';

sealed class TimelineEntry {
  const TimelineEntry(this.start, this.end);

  final DateTime start;
  final DateTime end;
}

class TimelineStay extends TimelineEntry {
  const TimelineStay(super.start, super.end, this.center, this.place, this.address);

  final GeoCoordinate center;
  final Place? place;
  final String? address;
}

class TimelineTrip extends TimelineEntry {
  const TimelineTrip(super.start, super.end, this.distanceMeters, this.topSpeedMps);

  final double distanceMeters;
  final double topSpeedMps;
}

class HistoryTimelineBuilder {
  const HistoryTimelineBuilder({
    this.stayRadiusMeters = 150,
    this.minStay = const Duration(minutes: 5),
  });

  final double stayRadiusMeters;
  final Duration minStay;

  List<TimelineEntry> build(List<LocationPoint> points, List<Place> places) {
    if (points.isEmpty) return const <TimelineEntry>[];
    final List<LocationPoint> sorted = List<LocationPoint>.of(points)
      ..sort((LocationPoint a, LocationPoint b) => a.timestamp.compareTo(b.timestamp));

    final List<List<LocationPoint>> clusters = <List<LocationPoint>>[];
    List<LocationPoint> current = <LocationPoint>[sorted.first];
    for (final LocationPoint p in sorted.skip(1)) {
      if (current.first.coordinate.distanceTo(p.coordinate) <= stayRadiusMeters) {
        current.add(p);
      } else {
        clusters.add(current);
        current = <LocationPoint>[p];
      }
    }
    clusters.add(current);

    final List<TimelineEntry> entries = <TimelineEntry>[];
    List<LocationPoint> moving = <LocationPoint>[];
    LocationPoint? departure; // último ponto da parada anterior
    for (final List<LocationPoint> cluster in clusters) {
      final Duration span = cluster.last.timestamp.difference(cluster.first.timestamp);
      if (span >= minStay || identical(cluster, clusters.first) || identical(cluster, clusters.last)) {
        if (moving.isNotEmpty) {
          entries.add(_trip(moving, departure, cluster.first));
          moving = <LocationPoint>[];
        }
        final GeoCoordinate center = cluster.first.coordinate;
        entries.add(TimelineStay(
          cluster.first.timestamp,
          cluster.last.timestamp,
          center,
          _placeFor(center, places),
          cluster.first.address,
        ));
        departure = cluster.last;
      } else {
        moving.addAll(cluster);
      }
    }
    return entries.reversed.toList();
  }

  TimelineTrip _trip(
    List<LocationPoint> moving,
    LocationPoint? departure,
    LocationPoint arrival,
  ) {
    double distance = 0;
    double top = 0;
    // O trajeto começa onde a parada anterior terminou.
    if (departure != null) {
      distance += departure.coordinate.distanceTo(moving.first.coordinate);
    }
    for (int i = 1; i < moving.length; i++) {
      distance += moving[i - 1].coordinate.distanceTo(moving[i].coordinate);
    }
    distance += moving.last.coordinate.distanceTo(arrival.coordinate);
    for (final LocationPoint p in moving) {
      if (p.speedMps > top) top = p.speedMps;
    }
    return TimelineTrip(
      (departure ?? moving.first).timestamp,
      arrival.timestamp,
      distance,
      top,
    );
  }

  Place? _placeFor(GeoCoordinate point, List<Place> places) {
    for (final Place place in places) {
      if (place.contains(point)) return place;
    }
    return null;
  }
}
