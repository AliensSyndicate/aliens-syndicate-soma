import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:uuid/uuid.dart';

import '../finance/data/store.dart';
import '../finance/domain/ledger.dart';

class Account {
  static Future<void>? _google;
  Future<void> login(bool apple) async {
    if (apple) {
      await FirebaseAuth.instance.signInWithProvider(
        AppleAuthProvider()
          ..addScope('email')
          ..addScope('name'),
      );
    } else {
      await (_google ??= GoogleSignIn.instance.initialize());
      final user = await GoogleSignIn.instance.authenticate();
      await FirebaseAuth.instance.signInWithCredential(
        GoogleAuthProvider.credential(idToken: user.authentication.idToken),
      );
    }
  }

  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();
    if (_google != null) await GoogleSignIn.instance.signOut();
  }
}

enum SyncState { local, working, saved, offline, conflict }

enum Resolution { device, remote }

enum Direction { upload, download, none, conflict }

Direction compare(String base, String local, String remote) {
  if (local == remote) return Direction.none;
  if (base == local) return Direction.download;
  if (base == remote) return Direction.upload;
  return Direction.conflict;
}

class Sync {
  final User user;
  final Store store;
  late final profile = FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid);
  late final ref = profile.collection('data').doc('ledger');
  StreamSubscription<DocumentSnapshot<Json>>? subscription;
  Timer? timer;
  bool busy = false, again = false, closed = false, profileDone = false;
  String? conflictPayload, conflictLocal;
  Sync(this.user, this.store);
  void start() {
    store.afterSave = run;
    subscription = ref.snapshots().listen((snap) {
      if (!snap.metadata.isFromCache && !snap.metadata.hasPendingWrites) run();
    }, onError: (Object _) => store.status = SyncState.offline);
    timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (store.status == SyncState.offline) run();
    });
    run();
  }

  void close() {
    closed = true;
    timer?.cancel();
    subscription?.cancel();
    store.afterSave = null;
  }

  Future<void> _cacheProfile() async {
    final cached = await FirebaseFirestore.instance.runTransaction<Json>((
      tx,
    ) async {
      final snap = await tx.get(profile);
      final data = snap.data();
      if (data != null) return data;
      final fields = {
        'uid': user.uid,
        'email': user.email ?? '',
        'name': user.displayName ?? '',
        'photo': user.photoURL ?? '',
        'provider': user.providerData.isEmpty
            ? 'anonymous'
            : user.providerData.first.providerId,
      };
      tx.set(profile, {
        ...fields,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return fields;
    });
    cached.remove('createdAt');
    cached.remove('updatedAt');
    await store.box.put('profile', jsonEncode(cached));
    profileDone = true;
  }

  Future<void> run([Resolution? resolution]) async {
    if (closed) return;
    if (busy) {
      again = true;
      return;
    }
    busy = true;
    try {
      store.status = SyncState.working;
      if (!profileDone) await _cacheProfile();
      if (closed) return;
      final blank = Ledger().encode();
      final base = store.box.get('base') ?? blank;
      final local = store.book.encode();
      final op = const Uuid().v4();
      final result = await FirebaseFirestore.instance
          .runTransaction<(Direction, String)>((tx) async {
            final data = (await tx.get(ref)).data();
            final remote = (data?['payload'] as String?) ?? blank;
            var decision = compare(base, local, remote);
            if (decision == Direction.conflict &&
                resolution != null &&
                remote == conflictPayload &&
                local == conflictLocal) {
              decision = resolution == Resolution.device
                  ? Direction.upload
                  : Direction.download;
            }
            if (closed) throw StateError('closed');
            if (decision == Direction.upload) {
              tx.set(ref, {
                'uid': user.uid,
                'operation': op,
                'payload': local,
                'revision': (data?['revision'] ?? 0) + 1,
                'updatedAt': FieldValue.serverTimestamp(),
              });
            }
            return (decision, remote);
          });
      if (closed) return;
      if (result.$1 == Direction.conflict) {
        conflictPayload = result.$2;
        conflictLocal = local;
        store.status = SyncState.conflict;
        return;
      }
      if (result.$1 == Direction.download) {
        if (!await store.accept(local, result.$2)) {
          again = true;
          return;
        }
      } else {
        await store.box.put('base', local);
      }
      conflictPayload = null;
      conflictLocal = null;
      store.status = SyncState.saved;
    } catch (_) {
      if (!closed) store.status = SyncState.offline;
    } finally {
      busy = false;
      if (again && !closed) {
        again = false;
        unawaited(run());
      }
    }
  }
}
