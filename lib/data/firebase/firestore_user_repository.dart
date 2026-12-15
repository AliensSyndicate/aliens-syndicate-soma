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
  Future<void> setActiveCircle(String uid, String? circleId) => _guard(
    () => _db.doc(FirestorePaths.user(uid)).update(<String, Object?>{
      'activeCircleId': circleId,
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
