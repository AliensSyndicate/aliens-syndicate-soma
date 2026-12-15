import '../../core/utils/geo.dart';
import '../../data/models/place.dart';

enum GeofenceTransitionType { enter, exit }

class GeofenceTransition {
  const GeofenceTransition(this.place, this.type);

  final Place place;
  final GeofenceTransitionType type;
}

/// Usa histerese ([exitBufferMeters]) para evitar alertas repetidos por oscilação de GPS na borda e ignora leituras piores que [maxAccuracyMeters].
class GeofenceEngine {
  GeofenceEngine({this.exitBufferMeters = 50, this.maxAccuracyMeters = 200});

  final double exitBufferMeters;
  final double maxAccuracyMeters;
  final Set<String> _inside = <String>{};
  bool _primed = false;

  Set<String> get insidePlaceIds => Set<String>.unmodifiable(_inside);

  /// Inicializa o estado atual sem gerar transições (primeira leitura após abrir o app).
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

  /// Local em que o membro está no momento (em sobreposições, vence o de menor raio).
  Place? currentPlace(List<Place> places) {
    final List<Place> inside = places.where((Place p) => _inside.contains(p.id)).toList()
      ..sort((Place a, Place b) => a.radiusMeters.compareTo(b.radiusMeters));
    return inside.isEmpty ? null : inside.first;
  }
}
