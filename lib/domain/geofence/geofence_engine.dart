import '../../core/utils/geo.dart';
import '../../data/models/place.dart';

enum GeofenceTransitionType { enter, exit }

class GeofenceTransition {
  const GeofenceTransition(this.place, this.type);

  final Place place;
  final GeofenceTransitionType type;
}

/// Usa histerese ([exitBufferMeters]), filtro de precisão ([maxAccuracyMeters])
/// e cooldown mínimo ([transitionCooldown]) para evitar alertas duplicados ou
/// falsos positivos por oscilação de GPS nas bordas do perímetro.
class GeofenceEngine {
  GeofenceEngine({
    this.exitBufferMeters = 50,
    this.maxAccuracyMeters = 200,
    this.transitionCooldown = Duration.zero,
  });

  final double exitBufferMeters;
  final double maxAccuracyMeters;
  final Duration transitionCooldown;
  final Set<String> _inside = <String>{};
  final Map<(String, GeofenceTransitionType), DateTime> _lastTransitionAt =
      <(String, GeofenceTransitionType), DateTime>{};
  bool _primed = false;

  Set<String> get insidePlaceIds => Set<String>.unmodifiable(_inside);

  /// Inicializa o estado atual sem gerar transições (primeira leitura após abrir o app).
  void prime(GeoCoordinate position, List<Place> places) {
    _inside
      ..clear()
      ..addAll(
        places.where((Place p) => p.contains(position)).map((Place p) => p.id),
      );
    _primed = true;
  }

  List<GeofenceTransition> update(
    GeoCoordinate position,
    double accuracyMeters,
    List<Place> places, {
    DateTime? now,
  }) {
    if (accuracyMeters > maxAccuracyMeters) return const <GeofenceTransition>[];
    if (!_primed) {
      prime(position, places);
      return const <GeofenceTransition>[];
    }
    final DateTime timestamp = now ?? DateTime.now();
    final List<GeofenceTransition> transitions = <GeofenceTransition>[];
    final Set<String> knownIds = places.map((Place p) => p.id).toSet();
    _inside.removeWhere((String id) => !knownIds.contains(id));
    _lastTransitionAt.removeWhere(
      ((String, GeofenceTransitionType) key, _) => !knownIds.contains(key.$1),
    );
    for (final Place place in places) {
      final double distance = place.center.distanceTo(position);
      final bool wasInside = _inside.contains(place.id);
      if (!wasInside && distance <= place.radiusMeters) {
        _inside.add(place.id);
        if (_shouldEmit(place, GeofenceTransitionType.enter, timestamp)) {
          _lastTransitionAt[(place.id, GeofenceTransitionType.enter)] =
              timestamp;
          transitions.add(
            GeofenceTransition(place, GeofenceTransitionType.enter),
          );
        }
      } else if (wasInside && distance > place.radiusMeters + exitBufferMeters) {
        _inside.remove(place.id);
        if (_shouldEmit(place, GeofenceTransitionType.exit, timestamp)) {
          _lastTransitionAt[(place.id, GeofenceTransitionType.exit)] =
              timestamp;
          transitions.add(
            GeofenceTransition(place, GeofenceTransitionType.exit),
          );
        }
      }
    }
    return transitions;
  }

  bool _shouldEmit(
    Place place,
    GeofenceTransitionType type,
    DateTime timestamp,
  ) {
    if (!place.isMonitoringActiveAt(timestamp)) return false;
    if (transitionCooldown <= Duration.zero) return true;
    final DateTime? last = _lastTransitionAt[(place.id, type)];
    if (last == null) return true;
    return timestamp.difference(last) >= transitionCooldown;
  }

  /// Local em que o membro está no momento (em sobreposições, vence o de menor raio).
  Place? currentPlace(List<Place> places) {
    final List<Place> inside =
        places.where((Place p) => _inside.contains(p.id)).toList()
          ..sort((Place a, Place b) => a.radiusMeters.compareTo(b.radiusMeters));
    return inside.isEmpty ? null : inside.first;
  }
}
