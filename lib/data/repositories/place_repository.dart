import '../models/place.dart';
import '../models/place_alert.dart';

abstract interface class PlaceRepository {
  Stream<List<Place>> watchPlaces(String circleId);

  Future<Place> savePlace(Place place);

  Future<void> deletePlace(String circleId, String placeId);

  Stream<List<PlaceAlert>> watchAlerts(String circleId);

  Future<void> saveAlert(PlaceAlert alert);

  String newPlaceId(String circleId);
}
