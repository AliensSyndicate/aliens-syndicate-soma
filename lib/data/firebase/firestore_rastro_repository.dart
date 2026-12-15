import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../models/rastro.dart';
import '../repositories/rastro_repository.dart';
import 'firebase_error_mapper.dart';
import 'firestore_paths.dart';

class FirestoreRastroRepository implements RastroRepository {
  FirestoreRastroRepository({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  }) : _db = firestore ?? FirebaseFirestore.instance,
       _storage = storage ?? FirebaseStorage.instance;

  final FirebaseFirestore _db;
  final FirebaseStorage _storage;

  @override
  Stream<List<Rastro>> watchRastros(String circleId, DateTime now) => _db
      .collection(FirestorePaths.rastros(circleId))
      .where('expiresAt', isGreaterThan: now.millisecondsSinceEpoch)
      .orderBy('expiresAt', descending: true)
      .snapshots()
      .map(
        (QuerySnapshot<Map<String, dynamic>> q) => q.docs
            .map(
              (QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                  Rastro.fromMap(d.data()),
            )
            .toList(),
      );

  @override
  String newRastroId(String circleId) =>
      _db.collection(FirestorePaths.rastros(circleId)).doc().id;

  @override
  Future<String> uploadVideo({
    required String storagePath,
    required Uint8List bytes,
    String contentType = 'video/mp4',
  }) async {
    try {
      final Reference ref = _storage.ref(storagePath);
      await ref.putData(
        bytes,
        SettableMetadata(
          contentType: contentType,
          cacheControl: 'public, max-age=86400',
          customMetadata: const <String, String>{'ttlHours': '24'},
        ),
      );
      return await ref.getDownloadURL();
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<String> uploadThumbnail({
    required String storagePath,
    required Uint8List bytes,
  }) => uploadVideo(
    storagePath: storagePath,
    bytes: bytes,
    contentType: 'image/jpeg',
  );

  @override
  Future<void> addRastro(Rastro rastro) async {
    try {
      final Map<String, dynamic> data = rastro.toMap()
        // A política de TTL do Firestore exige um campo Timestamp nativo.
        ..['expiresAtTimestamp'] = Timestamp.fromDate(rastro.expiresAt);
      await _db.doc(FirestorePaths.rastro(rastro.circleId, rastro.id)).set(data);
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> deleteRastro(Rastro rastro) async {
    try {
      await _db.doc(FirestorePaths.rastro(rastro.circleId, rastro.id)).delete();
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
    for (final String path in <String>[
      rastro.storagePath,
      if (rastro.thumbnailPath != null) rastro.thumbnailPath!,
    ]) {
      if (path.isEmpty) continue;
      try {
        await _storage.ref(path).delete();
      } on FirebaseException catch (e) {
        if (e.code != 'object-not-found') {
          throw FirebaseErrorMapper.map(e);
        }
      }
    }
  }
}
