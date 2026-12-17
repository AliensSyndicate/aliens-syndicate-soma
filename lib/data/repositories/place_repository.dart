import '../models/place.dart';
import '../models/place_alert.dart';

abstract interface class PlaceRepository {
  Stream<List<Place>> watchPlaces(String groupId);

  Future<Place> savePlace(Place place);

  Future<void> deletePlace(String groupId, String placeId);

  Stream<List<PlaceAlert>> watchAlerts(String groupId);

  Future<void> saveAlert(PlaceAlert alert);

  String newPlaceId(String groupId);
}
