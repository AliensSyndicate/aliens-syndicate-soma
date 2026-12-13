import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../models/app_user.dart';
import '../models/emergency_contact.dart';
import '../repositories/user_repository.dart';
import 'firebase_error_mapper.dart';
import 'firestore_paths.dart';

class FirestoreUserRepository implements UserRepository {
  FirestoreUserRepository({FirebaseFirestore? firestore, FirebaseStorage? storage})
      : _db = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance;

  final FirebaseFirestore _db;
  final FirebaseStorage _storage;

  @override
  Stream<AppUser?> watchUser(String uid) => _db.doc(FirestorePaths.user(uid)).snapshots().map(
        (DocumentSnapshot<Map<String, dynamic>> s) => s.exists ? AppUser.fromMap(s.data()!) : null,
      );

  @override
  Future<AppUser?> fetchUser(String uid) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> s = await _db.doc(FirestorePaths.user(uid)).get();
      return s.exists ? AppUser.fromMap(s.data()!) : null;
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> saveUser(AppUser user) => _guard(
        () => _db.doc(FirestorePaths.user(user.uid)).set(user.toMap(), SetOptions(merge: true)),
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
  Stream<List<EmergencyContact>> watchEmergencyContacts(String uid) => _db
      .collection(FirestorePaths.emergencyContacts(uid))
      .snapshots()
      .map((QuerySnapshot<Map<String, dynamic>> q) =>
          q.docs.map((QueryDocumentSnapshot<Map<String, dynamic>> d) => EmergencyContact.fromMap(d.data())).toList());

  @override
  Future<void> saveEmergencyContact(String uid, EmergencyContact contact) {
    final CollectionReference<Map<String, dynamic>> col =
        _db.collection(FirestorePaths.emergencyContacts(uid));
    final String id = contact.id.isEmpty ? col.doc().id : contact.id;
    return _guard(() => col.doc(id).set(EmergencyContact(id: id, name: contact.name, phone: contact.phone).toMap()));
  }

  @override
  Future<void> deleteEmergencyContact(String uid, String contactId) =>
      _guard(() => _db.collection(FirestorePaths.emergencyContacts(uid)).doc(contactId).delete());

  @override
  Future<void> deleteUserData(String uid) async {
    await _guard(() async {
      final QuerySnapshot<Map<String, dynamic>> contacts =
          await _db.collection(FirestorePaths.emergencyContacts(uid)).get();
      final WriteBatch batch = _db.batch();
      for (final QueryDocumentSnapshot<Map<String, dynamic>> d in contacts.docs) {
        batch.delete(d.reference);
      }
      batch.delete(_db.doc(FirestorePaths.user(uid)));
      await batch.commit();
    });
    try {
      await _storage.ref(FirestorePaths.photo(uid)).delete();
    } on FirebaseException {
      // No photo stored.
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
