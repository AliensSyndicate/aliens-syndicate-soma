import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/connection_profile.dart';
import '../repositories/connection_repository.dart';
import 'firestore_paths.dart';

/// Reads `connections/{pairId}`: one document per mutual connection, holding
/// both people's names and pictures so nobody needs to read the other's
/// private profile. Clients never write it (see the security rules).
class FirestoreConnectionRepository implements ConnectionRepository {
  FirestoreConnectionRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  Stream<List<ConnectionProfile>> watchConnections(String uid) => _db
      .collection(FirestorePaths.connections)
      .where('uids', arrayContains: uid)
      .snapshots()
      .map((QuerySnapshot<Map<String, dynamic>> q) {
        final List<ConnectionProfile> people = <ConnectionProfile>[];
        for (final QueryDocumentSnapshot<Map<String, dynamic>> d in q.docs) {
          final Map<String, dynamic> data = d.data();
          final List<String> uids = (data['uids'] as List<dynamic>)
              .cast<String>();
          final String other = uids.firstWhere((String id) => id != uid);
          final Map<String, dynamic> profile =
              ((data['profiles'] as Map<String, dynamic>)[other]
                  as Map<String, dynamic>);
          people.add(ConnectionProfile.fromMap(<String, dynamic>{
            ...profile,
            'uid': other,
          }));
        }
        return people..sort(
          (ConnectionProfile a, ConnectionProfile b) =>
              a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()),
        );
      });
}
