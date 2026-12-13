import '../../core/utils/geo.dart';
import '../../data/models/place.dart';

enum GeofenceTransitionType { enter, exit }

class GeofenceTransition {
  const GeofenceTransition(this.place, this.type);

  final Place place;
  final GeofenceTransitionType type;
}

/// Decides when a member arrives at or leaves a place.
///
/// Uses hysteresis so GPS jitter on the border does not produce repeated
/// alerts: a member enters when the fix is within the radius and leaves only
/// when it is beyond the radius plus [exitBuffer]. Fixes worse than
/// [maxAccuracy] are ignored.
class GeofenceEngine {
  GeofenceEngine({this.exitBufferMeters = 50, this.maxAccuracyMeters = 200});

  final double exitBufferMeters;
  final double maxAccuracyMeters;
  final Set<String> _inside = <String>{};
  bool _primed = false;

  Set<String> get insidePlaceIds => Set<String>.unmodifiable(_inside);

  /// Seeds the state without producing transitions (first fix after launch).
  void prime(GeoCoordinate position, List<Place> places) {
    _inside
      ..clear()
      ..addAll(places.where((Place p) => p.contains(position)).map((Place p) => p.id));
    _primed = true;
  }

  List<GeofenceTransition> update(
    GeoCoordinate position,
    double accuracyMeters,
    List<Place> places,
  ) {
    if (accuracyMeters > maxAccuracyMeters) return const <GeofenceTransition>[];
    if (!_primed) {
      prime(position, places);
      return const <GeofenceTransition>[];
    }
    final List<GeofenceTransition> transitions = <GeofenceTransition>[];
    final Set<String> knownIds = places.map((Place p) => p.id).toSet();
    _inside.removeWhere((String id) => !knownIds.contains(id));
    for (final Place place in places) {
      final double distance = place.center.distanceTo(position);
      final bool wasInside = _inside.contains(place.id);
      if (!wasInside && distance <= place.radiusMeters) {
        _inside.add(place.id);
        transitions.add(GeofenceTransition(place, GeofenceTransitionType.enter));
      } else if (wasInside && distance > place.radiusMeters + exitBufferMeters) {
        _inside.remove(place.id);
        transitions.add(GeofenceTransition(place, GeofenceTransitionType.exit));
      }
    }
    return transitions;
  }

  /// The place the member is currently in (smallest radius wins).
  Place? currentPlace(List<Place> places) {
    final List<Place> inside = places.where((Place p) => _inside.contains(p.id)).toList()
      ..sort((Place a, Place b) => a.radiusMeters.compareTo(b.radiusMeters));
    return inside.isEmpty ? null : inside.first;
  }
}
