import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../core/errors/app_exception.dart';
import '../models/app_user.dart';
import '../models/group.dart';
import '../models/group_member.dart';
import '../models/connection_profile.dart';
import '../../domain/privacy/sharing_level.dart';
import '../models/member_location.dart';
import '../repositories/group_repository.dart';
import 'firebase_error_mapper.dart';
import 'firestore_paths.dart';

class FirestoreGroupRepository implements GroupRepository {
  FirestoreGroupRepository({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  }) : _db = firestore ?? FirebaseFirestore.instance,
       _storage = storage ?? FirebaseStorage.instance;

  final FirebaseFirestore _db;
  final FirebaseStorage _storage;

  @override
  Stream<List<Group>> watchGroups(String uid) => _db
      .collection(FirestorePaths.groups)
      .where('memberIds', arrayContains: uid)
      .snapshots()
      .map(
        (QuerySnapshot<Map<String, dynamic>> q) =>
            q.docs
                .map(
                  (QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                      Group.fromMap(d.data()),
                )
                .toList()
              ..sort((Group a, Group b) => a.createdAt.compareTo(b.createdAt)),
      );

  /// Quanto esperar antes de tentar de novo o nível exato depois de cair no
  /// aproximado (o observador não pode ler as preferências do dono).
  static const Duration levelRetry = Duration(seconds: 60);

  /// Perfis vêm de `members/{uid}`; a localização, de documentos separados que as
  /// regras liberam por nível: `locations/exact` (só a quem o dono permitiu
  /// exata) e `locations/approx` (exata ou aproximada). Sem acesso a nenhum dos
  /// dois, o membro aparece sem posição.
  @override
  Stream<List<GroupMember>> watchMembers(String groupId, {String? viewerUid}) {
    late final StreamController<List<GroupMember>> out;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? membersSub;
    final Map<
      String,
      StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>
    >
    locSubs =
        <String, StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>>{};
    final Map<String, Timer> retries = <String, Timer>{};
    final Map<String, MemberLocation?> locations = <String, MemberLocation?>{};
    // Donos que não liberaram nenhum nível para este observador.
    final Set<String> denied = <String>{};
    List<GroupMember> base = const <GroupMember>[];

    void emit() {
      if (out.isClosed) return;
      out.add(<GroupMember>[
        for (final GroupMember m in base)
          // Sem permissão do dono: para quem observa, ele não compartilha.
          denied.contains(m.uid)
              ? m.copyWith(sharingLocation: false, clearLocation: true)
              : locations[m.uid] == null
              ? m.copyWith(clearLocation: true)
              : m.copyWith(location: locations[m.uid]),
      ]);
    }

    void watchLocation(String uid, {String level = 'exact'}) {
      locSubs.remove(uid)?.cancel();
      retries.remove(uid)?.cancel();
      locSubs[uid] = _db
          .doc(FirestorePaths.locationDoc(groupId, uid, level))
          .snapshots()
          .listen(
            (DocumentSnapshot<Map<String, dynamic>> s) {
              denied.remove(uid);
              locations[uid] = s.exists
                  ? MemberLocation.fromMap(s.data()!)
                  : null;
              emit();
            },
            onError: (Object _) {
              if (level == 'exact') {
                watchLocation(uid, level: 'approx');
                // Se o dono liberar o nível exato depois, volta a ele.
                retries[uid] = Timer(levelRetry, () => watchLocation(uid));
              } else {
                locations[uid] = null;
                denied.add(uid);
                emit();
                retries[uid] = Timer(levelRetry, () => watchLocation(uid));
              }
            },
          );
    }

    out = StreamController<List<GroupMember>>(
      onListen: () {
        membersSub = _db
            .collection(FirestorePaths.members(groupId))
            .snapshots()
            .listen((QuerySnapshot<Map<String, dynamic>> q) {
              base = q.docs
                  .map(
                    (QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                        GroupMember.fromMap(d.data()),
                  )
                  .toList();
              final Set<String> ids = base
                  .map((GroupMember m) => m.uid)
                  .toSet();
              for (final String gone
                  in locSubs.keys
                      .where((String u) => !ids.contains(u))
                      .toList()) {
                locSubs.remove(gone)?.cancel();
                retries.remove(gone)?.cancel();
                locations.remove(gone);
                denied.remove(gone);
              }
              for (final String uid in ids) {
                if (!locSubs.containsKey(uid)) watchLocation(uid);
              }
              emit();
            }, onError: out.addError);
      },
      onCancel: () async {
        await membersSub?.cancel();
        for (final StreamSubscription<DocumentSnapshot<Map<String, dynamic>>> s
            in locSubs.values) {
          await s.cancel();
        }
        for (final Timer t in retries.values) {
          t.cancel();
        }
      },
    );
    return out.stream;
  }

  @override
  Future<Group> createGroup({
    required String name,
    required AppUser owner,
  }) async {
    try {
      final DocumentReference<Map<String, dynamic>> ref = _db
          .collection(FirestorePaths.groups)
          .doc();
      final DateTime now = DateTime.now();
      final Group group = Group(
        id: ref.id,
        name: name.trim(),
        ownerId: owner.uid,
        memberIds: <String>[owner.uid],
        createdAt: now,
      );
      final WriteBatch batch = _db.batch()
        ..set(ref, group.toMap())
        ..set(
          _db.doc(FirestorePaths.member(group.id, owner.uid)),
          _memberFor(group.id, owner).toMap(),
        );
      await batch.commit();
      return group;
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> addMember(
    String groupId, {
    required AppUser adder,
    required ConnectionProfile person,
  }) async {
    try {
      final DocumentReference<Map<String, dynamic>> groupRef = _db.doc(
        FirestorePaths.group(groupId),
      );
      final Group group = Group.fromMap((await groupRef.get()).data()!);
      if (group.hasMember(person.uid)) {
        throw const AppException(AppErrorCode.alreadyMember);
      }
      if (group.isFull) throw const AppException(AppErrorCode.groupFull);
      // As regras de segurança recusam quem não for conexão de quem está adicionando.
      final WriteBatch batch = _db.batch()
        ..update(groupRef, <String, Object>{
          'memberIds': FieldValue.arrayUnion(<String>[person.uid]),
        })
        ..set(
          _db.doc(FirestorePaths.member(groupId, person.uid)),
          GroupMember(
            uid: person.uid,
            groupId: groupId,
            firstName: person.firstName,
            lastName: person.lastName,
            photoUrl: person.photoUrl,
            // Adicionado por outra pessoa: nada é compartilhado até ela optar por isso.
            sharingLocation: false,
            joinedAt: DateTime.now(),
          ).toMap(),
        );
      await batch.commit();
    } on AppException {
      rethrow;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw const AppException(AppErrorCode.notConnected);
      }
      throw FirebaseErrorMapper.map(e);
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> updateGroup(
    String groupId, {
    String? name,
    String? description,
  }) => _guard(
    () => _applyGroupChange(groupId, <String, Object?>{
      'name': ?name?.trim(),
      'description': ?description?.trim(),
    }),
  );

  @override
  Future<String> uploadGroupPhoto(String groupId, Uint8List bytes) async {
    try {
      final Reference ref = _storage.ref(FirestorePaths.groupPhoto(groupId));
      await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
      final String url = await ref.getDownloadURL();
      await _applyGroupChange(groupId, <String, Object?>{'photoUrl': url});
      return url;
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  Future<void> _applyGroupChange(
    String groupId,
    Map<String, Object?> changes,
  ) async {
    if (changes.isEmpty) return;
    await _db
        .doc(FirestorePaths.group(groupId))
        .update(changes.map((String k, Object? v) => MapEntry(k, v!)));
  }

  @override
  Future<void> leaveGroup(String groupId, String uid) async {
    try {
      final DocumentReference<Map<String, dynamic>> ref = _db.doc(
        FirestorePaths.group(groupId),
      );
      final Group group = Group.fromMap((await ref.get()).data()!);
      if (group.memberIds.every((String id) => id == uid)) {
        await _deleteGroup(group, uid);
        return;
      }
      await (_db.batch()
            ..delete(_db.doc(FirestorePaths.locationDoc(groupId, uid, 'exact')))
            ..delete(
              _db.doc(FirestorePaths.locationDoc(groupId, uid, 'approx')),
            )
            ..delete(_db.doc(FirestorePaths.member(groupId, uid)))
            ..update(ref, <String, Object>{
              'memberIds': FieldValue.arrayRemove(<String>[uid]),
            }))
          .commit();
    } on AppException {
      rethrow;
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> removeMember(String groupId, String uid) => _guard(() async {
    final DocumentReference<Map<String, dynamic>> ref = _db.doc(
      FirestorePaths.group(groupId),
    );
    await (_db.batch()
          ..update(ref, <String, Object>{
            'memberIds': FieldValue.arrayRemove(<String>[uid]),
          })
          ..delete(_db.doc(FirestorePaths.locationDoc(groupId, uid, 'exact')))
          ..delete(_db.doc(FirestorePaths.locationDoc(groupId, uid, 'approx')))
          ..delete(_db.doc(FirestorePaths.member(groupId, uid))))
        .commit();
  });

  /// Documentos excluídos por lote (o Firestore permite até 500 escritas por lote).
  static const int _batchSize = 400;

  /// Exclui o grupo quando o último membro sai: primeiro todo o conteúdo interno
  /// em lotes e, por fim, o grupo junto ao documento do último membro. As regras de
  /// segurança permitem isso apenas ao único membro restante; se falhar no meio,
  /// ele continua como membro e pode tentar sair novamente.
  Future<void> _deleteGroup(Group group, String lastUid) async {
    final String id = group.id;
    final List<DocumentReference<Map<String, dynamic>>> inside =
        <DocumentReference<Map<String, dynamic>>>[];

    Future<void> collect(String path) async {
      final QuerySnapshot<Map<String, dynamic>> q = await _db
          .collection(path)
          .get();
      inside.addAll(
        q.docs.map(
          (QueryDocumentSnapshot<Map<String, dynamic>> d) => d.reference,
        ),
      );
    }

    await collect(FirestorePaths.places(id));
    await collect(FirestorePaths.placeAlerts(id));
    await collect(FirestorePaths.events(id));
    final QuerySnapshot<Map<String, dynamic>> people = await _db
        .collection(FirestorePaths.members(id))
        .get();
    for (final QueryDocumentSnapshot<Map<String, dynamic>> m in people.docs) {
      await collect(FirestorePaths.history(id, m.id));
      await collect('${FirestorePaths.member(id, m.id)}/locations');
      if (m.id != lastUid) inside.add(m.reference);
    }

    for (int i = 0; i < inside.length; i += _batchSize) {
      final WriteBatch batch = _db.batch();
      for (final DocumentReference<Map<String, dynamic>> r
          in inside.skip(i).take(_batchSize)) {
        batch.delete(r);
      }
      await batch.commit();
    }
    await (_db.batch()
          ..delete(_db.doc(FirestorePaths.member(id, lastUid)))
          ..delete(_db.doc(FirestorePaths.group(id))))
        .commit();

    try {
      await _storage.ref(FirestorePaths.groupPhoto(id)).delete();
    } on Object {
      // A imagem não é essencial: ignora ausência ou recusa de exclusão.
    }
  }

  @override
  Future<void> setLocationSharing(
    String groupId,
    String uid, {
    required bool enabled,
  }) => _guard(() async {
    final WriteBatch batch = _db.batch()
      ..update(_db.doc(FirestorePaths.member(groupId, uid)), <String, Object?>{
        'sharingLocation': enabled,
      });
    // Pausar remove as posições publicadas: ninguém continua vendo a última.
    if (!enabled) {
      batch
        ..delete(_db.doc(FirestorePaths.locationDoc(groupId, uid, 'exact')))
        ..delete(_db.doc(FirestorePaths.locationDoc(groupId, uid, 'approx')));
    }
    await batch.commit();
  });

  @override
  Future<void> updateMemberProfile(String groupId, AppUser user) => _guard(
    () => _db.doc(FirestorePaths.member(groupId, user.uid)).update(
      <String, Object?>{
        'firstName': user.firstName,
        'lastName': user.lastName,
        'photoUrl': user.photoUrl,
      },
    ),
  );

  /// Grava a posição exata e a aproximada. As regras decidem quem lê cada uma.
  @override
  Future<void> publishLocation(
    String groupId,
    String uid,
    MemberLocation location,
  ) => _guard(
    () => _db.runTransaction((Transaction tx) async {
      final DocumentSnapshot<Map<String, dynamic>> member = await tx.get(
        _db.doc(FirestorePaths.member(groupId, uid)),
      );
      if (!member.exists || member.data()!['sharingLocation'] != true) return;
      final DocumentReference<Map<String, dynamic>> exact = _db.doc(
        FirestorePaths.locationDoc(groupId, uid, 'exact'),
      );
      final DocumentSnapshot<Map<String, dynamic>> stored = await tx.get(exact);
      if (stored.exists) {
        final MemberLocation old = MemberLocation.fromMap(stored.data()!);
        if (old.timestamp.isAfter(location.timestamp)) return;
      }
      tx
        ..set(exact, <String, dynamic>{...location.toMap(), 'groupId': groupId})
        ..set(
          _db.doc(FirestorePaths.locationDoc(groupId, uid, 'approx')),
          <String, dynamic>{
            ...LocationObfuscator.approximate(location).toMap(),
            'groupId': groupId,
          },
        );
    }),
  );

  @override
  Future<void> setLiveWatch(String groupId, String uid, {DateTime? until}) =>
      _guard(
        () => _db.doc(FirestorePaths.member(groupId, uid)).update(
          <String, Object?>{'liveWatchUntil': until?.millisecondsSinceEpoch},
        ),
      );

  GroupMember _memberFor(String groupId, AppUser user) => GroupMember(
    uid: user.uid,
    groupId: groupId,
    firstName: user.firstName,
    lastName: user.lastName,
    photoUrl: user.photoUrl,
    joinedAt: DateTime.now(),
  );

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }
}
