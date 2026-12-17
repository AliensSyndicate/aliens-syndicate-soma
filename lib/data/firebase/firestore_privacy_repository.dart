import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/privacy/sharing_level.dart';
import '../repositories/privacy_repository.dart';
import 'firebase_error_mapper.dart';
import 'firestore_paths.dart';

class FirestorePrivacyRepository implements PrivacyRepository {
  FirestorePrivacyRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  Stream<SharingPrefs> watch(String uid) => _db
      .doc(FirestorePaths.sharingPrefs(uid))
      .snapshots()
      .map(
        (DocumentSnapshot<Map<String, dynamic>> s) =>
            SharingPrefs.fromMap(s.data()),
      );

  @override
  Future<void> save(String uid, SharingPrefs prefs) async {
    try {
      await _db.doc(FirestorePaths.sharingPrefs(uid)).set(prefs.toMap());
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }
}
