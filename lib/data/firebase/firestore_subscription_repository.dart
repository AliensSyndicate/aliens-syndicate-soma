import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/plus/group_subscription.dart';
import '../repositories/subscription_repository.dart';

class FirestoreSubscriptionRepository implements SubscriptionRepository {
  FirestoreSubscriptionRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  Stream<GroupSubscription?> watchForGroup(String groupId) => _db
      .doc('groupSubscriptions/$groupId')
      .snapshots()
      .map(
        (DocumentSnapshot<Map<String, dynamic>> s) =>
            GroupSubscription.fromMap(groupId, s.data()),
      )
      // Sem permissão (saiu do grupo, grupo inativo) equivale a "sem dados".
      .handleError((Object _) {});

  @override
  Stream<List<GroupSubscription>> watchOwned(String uid) => _db
      .collection('groupSubscriptions')
      .where('ownerUid', isEqualTo: uid)
      .snapshots()
      .map(
        (QuerySnapshot<Map<String, dynamic>> q) => <GroupSubscription>[
          for (final QueryDocumentSnapshot<Map<String, dynamic>> d in q.docs)
            ?GroupSubscription.fromMap(d.id, d.data()),
        ],
      );
}
