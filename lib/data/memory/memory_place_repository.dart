import '../models/place.dart';
import '../models/place_alert.dart';
import '../repositories/place_repository.dart';
import 'memory_store.dart';

class MemoryPlaceRepository implements PlaceRepository {
  final MemoryCollection<Place> places = MemoryCollection<Place>();
  final MemoryCollection<PlaceAlert> alerts = MemoryCollection<PlaceAlert>();

  @override
  Stream<List<Place>> watchPlaces(String circleId) => places.watch(
    (Iterable<Place> all) =>
        all.where((Place p) => p.circleId == circleId).toList()
          ..sort((Place a, Place b) => a.createdAt.compareTo(b.createdAt)),
  );

  @override
  String newPlaceId(String circleId) => places.newId('place');

  @override
  Future<Place> savePlace(Place place) async {
    places.put(place.id, place);
    return place;
  }

  @override
  Future<void> deletePlace(String circleId, String placeId) async {
    places.remove(placeId);
    alerts.removeWhere((String _, PlaceAlert a) => a.placeId == placeId);
  }

  @override
  Stream<List<PlaceAlert>> watchAlerts(String circleId) => alerts.watch(
    (Iterable<PlaceAlert> all) =>
        all.where((PlaceAlert a) => a.circleId == circleId).toList(),
  );

  @override
  Future<void> saveAlert(PlaceAlert alert) async => alerts.put(alert.id, alert);
}
