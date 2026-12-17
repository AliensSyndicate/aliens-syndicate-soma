import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../models/group_invite.dart';
import '../repositories/invite_repository.dart';
import 'firebase_error_mapper.dart';

/// Chama a Cloud Function `invites`; leituras vêm do Firestore (regras só
/// deixam membros listarem convites e solicitações pendentes do próprio grupo).
class FirestoreInviteRepository implements InviteRepository {
  FirestoreInviteRepository({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  }) : _db = firestore ?? FirebaseFirestore.instance,
       _functions = functions ?? FirebaseFunctions.instance;

  final FirebaseFirestore _db;
  final FirebaseFunctions _functions;

  Future<Map<String, dynamic>> _call(Map<String, dynamic> payload) async {
    try {
      final HttpsCallableResult<Object?> result = await _functions
          .httpsCallable('invites')
          .call<Object?>(payload);
      final Object? data = result.data;
      return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<CreatedInvite> createInvite(String groupId, {Duration? ttl}) async {
    final Map<String, dynamic> r = await _call(<String, dynamic>{
      'action': 'create',
      'groupId': groupId,
      'ttlMs': ?ttl?.inMilliseconds,
    });
    return CreatedInvite(
      token: r['token'] as String,
      inviteId: r['inviteId'] as String,
      expiresAt: DateTime.fromMillisecondsSinceEpoch((r['expiresAt'] as num).toInt()),
    );
  }

  @override
  Future<void> revokeInvite(String groupId, String inviteId) async {
    await _call(<String, dynamic>{
      'action': 'revoke',
      'groupId': groupId,
      'inviteId': inviteId,
    });
  }

  @override
  Stream<List<GroupInvite>> watchInvites(String groupId) => _db
      .collection('groupInvites')
      .where('groupId', isEqualTo: groupId)
      .snapshots()
      .map(
        (QuerySnapshot<Map<String, dynamic>> q) =>
            q.docs
                .map(
                  (QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                      GroupInvite.fromMap(d.id, d.data()),
                )
                .toList()
              ..sort(
                (GroupInvite a, GroupInvite b) => b.createdAt.compareTo(a.createdAt),
              ),
      );

  @override
  Future<InvitePreview> preview(String token) async =>
      InvitePreview.fromMap(await _call(<String, dynamic>{'action': 'preview', 'token': token}));

  @override
  Future<JoinRequestStatus> requestJoin(String token) async {
    final Map<String, dynamic> r = await _call(<String, dynamic>{
      'action': 'request',
      'token': token,
    });
    return r['status'] == 'approved'
        ? JoinRequestStatus.approved
        : JoinRequestStatus.pending;
  }

  @override
  Future<void> cancelRequest(String token) async {
    await _call(<String, dynamic>{'action': 'cancel', 'token': token});
  }

  @override
  Stream<List<JoinRequest>> watchPendingRequests(String groupId) => _db
      .collection('groupJoinRequests')
      .where('groupId', isEqualTo: groupId)
      .where('status', isEqualTo: 'pending')
      .snapshots()
      .map(
        (QuerySnapshot<Map<String, dynamic>> q) =>
            q.docs
                .map(
                  (QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                      JoinRequest.fromMap(d.data()),
                )
                .toList()
              ..sort((JoinRequest a, JoinRequest b) => a.createdAt.compareTo(b.createdAt)),
      );

  @override
  Future<void> decide(String groupId, String requesterUid, {required bool approve}) async {
    await _call(<String, dynamic>{
      'action': 'decide',
      'groupId': groupId,
      'requesterUid': requesterUid,
      'approve': approve,
    });
  }
}
