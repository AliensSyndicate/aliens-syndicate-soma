import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../models/app_user.dart';
import '../repositories/user_repository.dart';
import 'firebase_error_mapper.dart';
import 'firestore_paths.dart';

class FirestoreUserRepository implements UserRepository {
  FirestoreUserRepository({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  }) : _db = firestore ?? FirebaseFirestore.instance,
       _storage = storage ?? FirebaseStorage.instance;

  final FirebaseFirestore _db;
  final FirebaseStorage _storage;

  @override
  Stream<AppUser?> watchUser(String uid) => _db
      .doc(FirestorePaths.user(uid))
      .snapshots()
      .map(
        (DocumentSnapshot<Map<String, dynamic>> s) =>
            s.exists ? AppUser.fromMap(s.data()!) : null,
      );

  @override
  Future<AppUser?> fetchUser(String uid) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> s = await _db
          .doc(FirestorePaths.user(uid))
          .get();
      return s.exists ? AppUser.fromMap(s.data()!) : null;
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> saveUser(AppUser user) => _guard(
    () => _db
        .doc(FirestorePaths.user(user.uid))
        .set(user.toMap(), SetOptions(merge: true)),
  );

  @override
  Future<void> setActiveGroup(String uid, String? groupId) => _guard(
    () => _db.doc(FirestorePaths.user(uid)).update(<String, Object?>{
      'activeGroupId': groupId,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    }),
  );

  @override
  Future<String> uploadPhoto(String uid, Uint8List bytes) async {
    try {
      final Reference ref = _storage.ref(FirestorePaths.photo(uid));
      await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
      return await ref.getDownloadURL();
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> deleteUserData(String uid) async {
    await _guard(() async {
      // Locais (e suas cópias nos grupos), aparelhos de push e preferências de
      // privacidade não podem sobreviver à conta: ficam em subcoleções/documentos
      // próprios que a exclusão do perfil não leva junto.
      final QuerySnapshot<Map<String, dynamic>> places = await _db
          .collection(FirestorePaths.userPlaces(uid))
          .get();
      final QuerySnapshot<Map<String, dynamic>> devices = await _db
          .collection('${FirestorePaths.user(uid)}/devices')
          .get();
      final WriteBatch batch = _db.batch();
      for (final QueryDocumentSnapshot<Map<String, dynamic>> d in places.docs) {
        final List<dynamic> shared =
            (d.data()['sharedGroupIds'] as List<dynamic>?) ?? const <dynamic>[];
        for (final Object? g in shared) {
          batch.delete(_db.doc('${FirestorePaths.places(g as String)}/${d.id}'));
        }
        batch.delete(d.reference);
      }
      for (final QueryDocumentSnapshot<Map<String, dynamic>> d in devices.docs) {
        batch.delete(d.reference);
      }
      batch.delete(_db.doc(FirestorePaths.sharingPrefs(uid)));
      await batch.commit();
      await _db.doc(FirestorePaths.user(uid)).delete();
    });
    try {
      await _storage.ref(FirestorePaths.photo(uid)).delete();
    } on FirebaseException {
      // Nenhuma foto armazenada.
    }
  }

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }
}
