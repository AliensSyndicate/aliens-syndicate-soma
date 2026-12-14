import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../../domain/connections/user_code.dart';
import '../models/connection_profile.dart';
import '../models/connection_user.dart';
import '../repositories/connection_repository.dart';
import 'firebase_error_mapper.dart';
import 'firestore_paths.dart';

/// Reads `connections/{pairId}`: one document per mutual connection, holding
/// both people's names and pictures so nobody needs to read the other's
/// private profile. Everything that changes a relationship goes through the
/// `connections` Cloud Function: clients never write these collections (see
/// the security rules).
class FirestoreConnectionRepository implements ConnectionRepository {
  FirestoreConnectionRepository({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  }) : _db = firestore ?? FirebaseFirestore.instance,
       _functions = functions ?? FirebaseFunctions.instance;

  final FirebaseFirestore _db;
  final FirebaseFunctions _functions;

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

  @override
  Stream<void> watchChanges(String uid) {
    final List<Query<Map<String, dynamic>>> queries =
        <Query<Map<String, dynamic>>>[
          _db
              .collection(FirestorePaths.followRequests)
              .where('requesterId', isEqualTo: uid),
          _db
              .collection(FirestorePaths.followRequests)
              .where('targetId', isEqualTo: uid),
          _db
              .collection(FirestorePaths.followRelations)
              .where('followerId', isEqualTo: uid),
          _db
              .collection(FirestorePaths.followRelations)
              .where('followingId', isEqualTo: uid),
        ];
    late final StreamController<void> controller;
    final List<StreamSubscription<void>> subscriptions =
        <StreamSubscription<void>>[];
    controller = StreamController<void>(
      onListen: () {
        for (final Query<Map<String, dynamic>> query in queries) {
          // The first snapshot is what the screen already loaded.
          subscriptions.add(
            query
                .snapshots(includeMetadataChanges: false)
                .skip(1)
                .listen(
                  (_) => controller.add(null),
                  onError: controller.addError,
                ),
          );
        }
      },
      onCancel: () async {
        for (final StreamSubscription<void> s in subscriptions) {
          await s.cancel();
        }
      },
    );
    return controller.stream;
  }

  @override
  Future<ConnectionsPage> list(
    String uid, {
    required ConnectionsTab tab,
    String query = '',
    String? cursor,
  }) async {
    final Map<String, dynamic> data = await _call(<String, dynamic>{
      'action': 'list',
      'tab': tab.name,
      'query': query,
      'cursor': ?cursor,
    });
    return ConnectionsPage(
      _users(data['users']),
      data['nextCursor'] as String?,
    );
  }

  @override
  Future<ConnectionUser?> lookup(String uid, String code) async {
    final String? normalized = UserCode.normalize(code);
    if (normalized == null) return null;
    final Map<String, dynamic> data = await _call(<String, dynamic>{
      'action': 'lookup',
      'code': normalized,
    });
    final List<ConnectionUser> found = _users(<Object?>[data['user']]);
    return found.isEmpty ? null : found.first;
  }

  @override
  Future<void> update(
    String uid,
    ConnectionUser user,
    ConnectionAction action,
  ) async {
    await _call(<String, dynamic>{
      'action': action.name,
      'targetId': user.id,
      'requestId': ?user.requestId,
    });
  }

  @override
  Future<String?> ensureCode(String uid) async {
    final Map<String, dynamic> data = await _call(<String, dynamic>{
      'action': 'ensureCode',
    });
    return data['userCode'] as String?;
  }

  Future<Map<String, dynamic>> _call(Map<String, dynamic> payload) async {
    try {
      final HttpsCallableResult<Object?> result = await _functions
          .httpsCallable('connections')
          .call<Object?>(payload);
      return _asMap(result.data);
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  static Map<String, dynamic> _asMap(Object? value) => value is Map
      ? Map<String, dynamic>.from(value)
      : const <String, dynamic>{};

  static List<ConnectionUser> _users(Object? value) => <ConnectionUser>[
    if (value is List)
      for (final Object? item in value)
        if (item is Map) ConnectionUser.fromMap(_asMap(item)),
  ];
}
