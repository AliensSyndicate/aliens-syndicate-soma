import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/place.dart';
import '../models/place_alert.dart';
import '../repositories/place_repository.dart';
import 'firebase_error_mapper.dart';
import 'firestore_paths.dart';

class FirestorePlaceRepository implements PlaceRepository {
  FirestorePlaceRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  Stream<List<Place>> watchPlaces(String circleId) => _db
      .collection(FirestorePaths.places(circleId))
      .snapshots()
      .map(
        (QuerySnapshot<Map<String, dynamic>> q) =>
            q.docs
                .map(
                  (QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                      Place.fromMap(d.data()),
                )
                .toList()
              ..sort((Place a, Place b) => a.createdAt.compareTo(b.createdAt)),
      );

  @override
  String newPlaceId(String circleId) =>
      _db.collection(FirestorePaths.places(circleId)).doc().id;

  @override
  Future<Place> savePlace(Place place) async {
    try {
      await _db
          .collection(FirestorePaths.places(place.circleId))
          .doc(place.id)
          .set(place.toMap());
      return place;
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> deletePlace(String circleId, String placeId) async {
    try {
      final QuerySnapshot<Map<String, dynamic>> alerts = await _db
          .collection(FirestorePaths.placeAlerts(circleId))
          .where('placeId', isEqualTo: placeId)
          .get();
      final WriteBatch batch = _db.batch()
        ..delete(_db.collection(FirestorePaths.places(circleId)).doc(placeId));
      for (final QueryDocumentSnapshot<Map<String, dynamic>> d in alerts.docs) {
        batch.delete(d.reference);
      }
      await batch.commit();
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Stream<List<PlaceAlert>> watchAlerts(String circleId) => _db
      .collection(FirestorePaths.placeAlerts(circleId))
      .snapshots()
      .map(
        (QuerySnapshot<Map<String, dynamic>> q) => q.docs
            .map(
              (QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                  PlaceAlert.fromMap(d.data()),
            )
            .toList(),
      );

  @override
  Future<void> saveAlert(PlaceAlert alert) async {
    try {
      await _db
          .collection(FirestorePaths.placeAlerts(alert.circleId))
          .doc(alert.id)
          .set(alert.toMap());
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }
}
