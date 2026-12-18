import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../models/place.dart';
import '../models/place_alert.dart';
import '../repositories/place_repository.dart';
import 'firebase_error_mapper.dart';
import 'firestore_paths.dart';

class FirestorePlaceRepository implements PlaceRepository {
  FirestorePlaceRepository({FirebaseFirestore? firestore, FirebaseStorage? storage})
    : _db = firestore ?? FirebaseFirestore.instance,
      _storage = storage ?? FirebaseStorage.instance;

  final FirebaseFirestore _db;
  final FirebaseStorage _storage;

  @override
  Future<String> uploadPlacePhoto(String uid, String placeId, Uint8List bytes) async {
    try {
      final Reference ref = _storage.ref(FirestorePaths.placePhoto(uid, placeId));
      await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
      return await ref.getDownloadURL();
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Stream<List<Place>> watchPlaces(String groupId) => _db
      .collection(FirestorePaths.places(groupId))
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
  Stream<List<Place>> watchOwnPlaces(String uid) => _db
      .collection(FirestorePaths.userPlaces(uid))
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
  String newPlaceId(String uid) =>
      _db.collection(FirestorePaths.userPlaces(uid)).doc().id;

  @override
  Future<Place> saveOwnPlace(
    Place place, {
    List<String> previousShared = const <String>[],
  }) async {
    try {
      final Place master = place.copyWith(groupId: '');
      final List<String> removed = previousShared
          .where((String g) => !master.sharedGroupIds.contains(g))
          .toList();
      // Alertas dos grupos de onde o local saiu (consulta antes do lote).
      final List<DocumentReference<Map<String, dynamic>>> staleAlerts =
          <DocumentReference<Map<String, dynamic>>>[];
      for (final String g in removed) {
        staleAlerts.addAll(await _alertRefs(g, master.id));
      }
      final WriteBatch batch = _db.batch()
        ..set(
          _db.collection(FirestorePaths.userPlaces(master.createdBy)).doc(master.id),
          master.toMap(),
        );
      for (final String g in master.sharedGroupIds) {
        batch.set(
          _db.collection(FirestorePaths.places(g)).doc(master.id),
          master
              .copyWith(groupId: g, sharedGroupIds: const <String>[])
              .toMap(),
        );
      }
      for (final String g in removed) {
        batch.delete(_db.collection(FirestorePaths.places(g)).doc(master.id));
      }
      for (final DocumentReference<Map<String, dynamic>> r in staleAlerts) {
        batch.delete(r);
      }
      await batch.commit();
      return master;
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  /// Alertas do local em um grupo. Quem já saiu do grupo não consegue listá-los;
  /// nesse caso eles ficam órfãos (sem efeito, pois o local some do grupo).
  Future<List<DocumentReference<Map<String, dynamic>>>> _alertRefs(
    String groupId,
    String placeId,
  ) async {
    try {
      final QuerySnapshot<Map<String, dynamic>> q = await _db
          .collection(FirestorePaths.placeAlerts(groupId))
          .where('placeId', isEqualTo: placeId)
          .get();
      return q.docs
          .map((QueryDocumentSnapshot<Map<String, dynamic>> d) => d.reference)
          .toList();
    } on FirebaseException {
      return <DocumentReference<Map<String, dynamic>>>[];
    }
  }

  @override
  Future<void> deleteOwnPlace(Place place) async {
    try {
      final List<DocumentReference<Map<String, dynamic>>> refs =
          <DocumentReference<Map<String, dynamic>>>[
            _db.collection(FirestorePaths.userPlaces(place.createdBy)).doc(place.id),
          ];
      for (final String g in place.sharedGroupIds) {
        refs.add(_db.collection(FirestorePaths.places(g)).doc(place.id));
        refs.addAll(await _alertRefs(g, place.id));
      }
      final WriteBatch batch = _db.batch();
      for (final DocumentReference<Map<String, dynamic>> r in refs) {
        batch.delete(r);
      }
      await batch.commit();
      if (place.photoUrl != null) {
        // A foto não é usada por mais ninguém; falhar aqui não desfaz a exclusão.
        try {
          await _storage.ref(FirestorePaths.placePhoto(place.createdBy, place.id)).delete();
        } on Object {
          // ignora
        }
      }
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Stream<List<PlaceAlert>> watchAlerts(String groupId) => _db
      .collection(FirestorePaths.placeAlerts(groupId))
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
          .collection(FirestorePaths.placeAlerts(alert.groupId))
          .doc(alert.id)
          .set(alert.toMap());
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }
}
