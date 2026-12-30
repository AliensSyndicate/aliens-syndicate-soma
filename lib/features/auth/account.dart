import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:crypto/crypto.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';

import '../finance/data/attachments.dart';
import '../finance/data/entry_codec.dart';
import '../finance/data/store.dart';
import '../finance/domain/ledger.dart';

class Account {
  static Future<void>? _google;

  static const _initTimeout = Duration(seconds: 15);
  static const _firebaseSignInTimeout = Duration(seconds: 20);
  static const _providerSignInTimeout = Duration(seconds: 30);

  // Opcional via --dart-define; no Android, o plugin lê default_web_client_id do google-services.json.
  static const _googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );
  static const _googleClientId = String.fromEnvironment('GOOGLE_CLIENT_ID');

  static Future<void> _initGoogle() {
    final pending = _google;
    if (pending != null) return pending;
    debugPrint('[Auth] google:init:start');
    final init = GoogleSignIn.instance
        .initialize(
          clientId: _googleClientId.isEmpty ? null : _googleClientId,
          serverClientId: _googleServerClientId.isEmpty
              ? null
              : _googleServerClientId,
        )
        .timeout(_initTimeout)
        .then((_) => debugPrint('[Auth] google:init:ok'));
    _google = init;
    return init.catchError((Object error, StackTrace stack) {
      debugPrint('[Auth] google:init:error type=${error.runtimeType}');
      if (identical(_google, init)) _google = null;
      Error.throwWithStackTrace(error, stack);
    });
  }

  static bool needsPassword(User user) {
    final providers = user.providerData.map((p) => p.providerId);
    return !providers.contains('google.com') &&
        !providers.contains('apple.com');
  }

  Future<void> login(bool apple) async {
    debugPrint('[Auth] login:start provider=${apple ? 'apple' : 'google'}');
    if (apple) {
      await FirebaseAuth.instance
          .signInWithProvider(
            AppleAuthProvider()
              ..addScope('email')
              ..addScope('name'),
          )
          .timeout(_providerSignInTimeout);
      debugPrint('[Auth] firebase:sign_in:ok provider=apple');
    } else {
      await _initGoogle();
      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        debugPrint('[Auth] google:unsupported');
        throw const GoogleSignInException(
          code: GoogleSignInExceptionCode.clientConfigurationError,
          description: 'Autenticação Google indisponível nesta plataforma.',
        );
      }
      debugPrint('[Auth] google:picker:open');
      final user = await GoogleSignIn.instance.authenticate();
      debugPrint('[Auth] google:picker:selected');
      final idToken = user.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        debugPrint('[Auth] google:credential:missing_id_token');
        throw const GoogleSignInException(
          code: GoogleSignInExceptionCode.unknownError,
          description: 'Token de autenticação ausente.',
        );
      }
      debugPrint('[Auth] google:credential:ok');
      debugPrint('[Auth] firebase:sign_in:start provider=google');
      await FirebaseAuth.instance
          .signInWithCredential(GoogleAuthProvider.credential(idToken: idToken))
          .timeout(_firebaseSignInTimeout);
      debugPrint('[Auth] firebase:sign_in:ok provider=google');
    }
  }

  Future<void> emailLogin(
    String email,
    String password, {
    required bool create,
  }) async {
    final auth = FirebaseAuth.instance;
    if (create) {
      await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
    } else {
      await auth.signInWithEmailAndPassword(email: email, password: password);
    }
  }

  Future<void> resetPassword(String email) =>
      FirebaseAuth.instance.sendPasswordResetEmail(email: email);

  /// Apaga nuvem, login e dados da conta neste aparelho.
  Future<void> delete(Sync sync, Store store, {String password = ''}) async {
    final user = sync.user;
    final usedGoogle = user.providerData.any(
      (p) => p.providerId == 'google.com',
    );
    final files = [
      for (final series in store.book.series)
        for (final bill in [series.base, ...series.exceptions.values.nonNulls])
          ...bill.attachments,
    ];
    final userBox = store.box.name;
    final cartsBox = 'carts_uid_${sha256.convert(utf8.encode(user.uid))}';
    await _ensureRecentLogin(user, password);
    await sync.erase();
    await user.delete();
    // Em alguns aparelhos user.delete() não dispara authStateChanges(null) sozinho.
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    await _cleanupLocal(
      files: files,
      store: store,
      userBox: userBox,
      cartsBox: cartsBox,
      google: _google != null || usedGoogle,
    );
  }

  Future<void> _cleanupLocal({
    required List<Attachment> files,
    required Store store,
    required String userBox,
    required String cartsBox,
    required bool google,
  }) async {
    for (final file in files) {
      try {
        await deleteAttachment(file);
      } catch (_) {}
    }
    try {
      await store.reminders?.plugin.cancelAll();
    } catch (_) {}
    try {
      await store.box.clear();
    } catch (_) {}
    try {
      await Hive.deleteBoxFromDisk(userBox);
    } catch (_) {}
    try {
      await Hive.deleteBoxFromDisk(cartsBox);
    } catch (_) {}
    if (google) {
      try {
        await _initGoogle();
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
  }

  /// Garante sessão recente sem abrir modal de provedor externo.
  Future<void> _ensureRecentLogin(User user, String password) async {
    if (needsPassword(user)) {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: user.email!, password: password),
      );
      return;
    }
    final token = await user.getIdTokenResult();
    final authTime = token.authTime;
    // O Firebase rejeita user.delete() se o login tiver mais de 5 minutos.
    if (authTime != null &&
        DateTime.now().difference(authTime) >=
            const Duration(minutes: 4, seconds: 30)) {
      throw FirebaseAuthException(code: 'requires-recent-login');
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

Direction compare(
  String base,
  String local,
  String remote, {
  bool localEmpty = false,
}) {
  if (local == remote) return Direction.none;
  if (base == local || (base.isEmpty && localEmpty && remote.isNotEmpty)) {
    return Direction.download;
  }
  if (base == remote) return Direction.upload;
  return Direction.conflict;
}

/// Une configurações locais (criadas sem login) com as da nuvem sem perder itens.
String mergeSettingsJson(String localRaw, String remoteRaw) {
  final merged = joinLedger({settingsKey: remoteRaw});
  final local = joinLedger({settingsKey: localRaw});
  mergeLedgerInto(merged, local);
  return splitLedger(merged)[settingsKey]!;
}

/// Remoção grava registro vazio, para chegar aos outros aparelhos.
class Sync {
  final User user;
  final Store store;
  late final profile = FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid);
  late final entries = FirebaseFirestore.instance.collection('entries');
  late final mine = entries.where('uid', isEqualTo: user.uid);
  // Caminho antigo (livro inteiro), lido só para migrar.
  late final legacyRef = profile.collection('data').doc('ledger');
  StreamSubscription<QuerySnapshot<Json>>? subscription;
  Timer? timer;
  bool busy = false, again = false, closed = false, profileDone = false;
  String? conflictRemote, conflictLocal;
  final Map<String, String> _published = {};
  final Set<Future<void>> _pendingWrites = {};
  Sync(this.user, this.store);

  static const _collections = ['entries', 'creditCards', 'accounts'];

  /// Para a sincronização e apaga todos os documentos da conta no servidor.
  Future<void> erase() async {
    close();
    while (busy) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    if (_pendingWrites.isNotEmpty) {
      await Future.wait(_pendingWrites.toList(), eagerError: false);
    }
    try {
      await FirebaseFirestore.instance.waitForPendingWrites();
      const server = GetOptions(source: Source.server);
      for (var pass = 0; pass < 3; pass++) {
        final refs = <DocumentReference>[
          for (final name in _collections)
            ...(await FirebaseFirestore.instance
                    .collection(name)
                    .where('uid', isEqualTo: user.uid)
                    .get(server))
                .docs
                .map((d) => d.reference),
          if (pass == 0 || (await legacyRef.get(server)).exists) legacyRef,
          if (pass == 0 || (await profile.get(server)).exists) profile,
        ];
        if (refs.isEmpty) return;
        // O Firestore aceita no máximo 500 operações por lote.
        for (var i = 0; i < refs.length; i += 500) {
          final batch = FirebaseFirestore.instance.batch();
          refs.skip(i).take(500).forEach(batch.delete);
          await batch.commit();
        }
      }
      for (final name in _collections) {
        final left = await FirebaseFirestore.instance
            .collection(name)
            .where('uid', isEqualTo: user.uid)
            .limit(1)
            .get(server);
        if (left.docs.isNotEmpty) {
          throw StateError('Documentos restantes em $name');
        }
      }
      if ((await legacyRef.get(server)).exists ||
          (await profile.get(server)).exists) {
        throw StateError('Documentos de perfil restantes');
      }
    } catch (_) {
      closed = false;
      start();
      rethrow;
    }
  }

  String docId(String key) => key == settingsKey ? '${user.uid}_settings' : key;
  String keyOf(String id) => id == '${user.uid}_settings' ? settingsKey : id;

  void start() {
    store.afterSave = run;
    unawaited(_assignIds());
    subscription = mine.snapshots().listen((snap) {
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

  /// Cartões e contas antigos ainda não têm id, que vira o nome do documento.
  Future<void> _assignIds() async {
    bool missing(Json r) => r['id'] == null;
    if (!store.book.cards.any(missing) && !store.book.accounts.any(missing)) {
      return;
    }
    await store.write((book) {
      for (final r in [...book.cards, ...book.accounts]) {
        r.putIfAbsent('id', () => const Uuid().v4());
      }
    });
  }

  /// Envia cada cartão e conta para sua coleção, associado ao uid. Sem esperar
  /// a confirmação: o Firestore guarda a escrita e envia quando houver rede.
  void _publishRecords() {
    for (final card in store.book.cards) {
      _send('creditCards', card, _cardFields);
    }
    for (final account in store.book.accounts) {
      _send('accounts', account, _accountFields);
    }
  }

  static const _cardFields = [
    'name',
    'holder',
    'bank',
    'brand',
    'limit',
    'expiry',
    'last',
    'closing',
    'due',
    'numberEnc',
  ];
  static const _accountFields = ['name', 'bank', 'type', 'agency', 'numberEnc'];

  void _send(String collection, Json record, List<String> fields) {
    if (closed) return;
    final id = record['id'] as String?;
    if (id == null) return;
    final key = '$collection/$id';
    final data = {
      for (final f in fields)
        if (record[f] != null) f: record[f],
      'uid': user.uid,
    };
    final encoded = jsonEncode(data);
    if (_published[key] == encoded) return;
    _published[key] = encoded;
    late final Future<void> write;
    write = FirebaseFirestore.instance
        .collection(collection)
        .doc(id)
        .set(data, SetOptions(merge: true))
        .then<void>(
          (_) {},
          onError: (Object _) {
            if (_published[key] == encoded) _published.remove(key);
          },
        )
        .whenComplete(() => _pendingWrites.remove(write));
    _pendingWrites.add(write);
  }

  // Só remove os cadastros selecionados, depois de sincronizar o livro.
  Future<void> _clearRecords(String pending) async {
    final paths = List<String>.from(jsonDecode(pending)).toSet();
    for (final collection in ['creditCards', 'accounts']) {
      if (closed) return;
      final keep = collection == 'creditCards'
          ? store.book.cards
          : store.book.accounts;
      final ids = keep.map((r) => r['id']).toSet();
      final snapshot = await FirebaseFirestore.instance
          .collection(collection)
          .where('uid', isEqualTo: user.uid)
          .get(const GetOptions(source: Source.server));
      for (final doc in snapshot.docs) {
        if (closed) return;
        if (paths.contains(doc.reference.path) && !ids.contains(doc.id)) {
          await doc.reference.delete();
          _published.remove(doc.reference.path);
        }
      }
    }
    if (store.box.get('clearRecords') == pending) {
      await store.box.delete('clearRecords');
    }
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

  /// Última versão sincronizada de cada registro. Formato antigo: livro inteiro.
  Map<String, String> _base() {
    final raw = store.box.get('base');
    if (raw == null) return {};
    if (raw.startsWith('{"version":')) return splitLedger(Ledger.decode(raw));
    return Map<String, String>.from(jsonDecode(raw) as Json);
  }

  void _setBase(Map<String, String> base, String key, String value) {
    if (value.isEmpty) {
      base.remove(key);
    } else {
      base[key] = value;
    }
  }

  /// Registros vivos na nuvem. Se não há nenhum registro, migra o livro antigo.
  Future<Map<String, String>> _remote() async {
    // Sem rede, o cache pode estar velho e apagaria o que foi salvo no aparelho.
    const server = GetOptions(source: Source.server);
    final snap = await mine.get(server);
    if (snap.docs.isEmpty) {
      final legacy =
          (await legacyRef.get(server)).data()?['payload'] as String?;
      if (legacy == null) return {};
      final parts = splitLedger(Ledger.decode(legacy));
      final batch = FirebaseFirestore.instance.batch();
      for (final e in parts.entries) {
        batch.set(entries.doc(docId(e.key)), {
          'uid': user.uid,
          'deleted': false,
          'payload': e.value,
          'operation': const Uuid().v4(),
          'revision': 1,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
      return parts;
    }
    return {
      for (final d in snap.docs)
        if (d.data()['deleted'] != true)
          keyOf(d.id): d.data()['payload'] as String,
    };
  }

  /// Grava um registro se ele não mudou na nuvem desde [seen].
  Future<void> _upload(String key, String payload, String seen) async {
    final ref = entries.doc(docId(key));
    final op = const Uuid().v4();
    await FirebaseFirestore.instance.runTransaction((tx) async {
      final data = (await tx.get(ref)).data();
      final now = data == null || data['deleted'] == true
          ? ''
          : data['payload'] as String;
      if (now != seen) throw StateError('changed');
      tx.set(ref, {
        'uid': user.uid,
        'deleted': payload.isEmpty,
        'payload': payload,
        'operation': op,
        'revision': ((data?['revision'] as int?) ?? 0) + 1,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> run([Resolution? resolution]) async {
    if (closed) return;
    if (busy) {
      again = true;
      return;
    }
    busy = true;
    var next = <String, String>{};
    try {
      final base = _base();
      next = Map.of(base);
      store.status = SyncState.working;
      if (!profileDone) await _cacheProfile();
      if (closed) return;
      _publishRecords();
      final book = store.book;
      final pending = store.box.get('clearRecords');
      final localRaw = book.encode();
      final local = splitLedger(book);
      final remote = await _remote();
      if (closed) return;
      final keys = {...base.keys, ...local.keys, ...remote.keys};
      final uploads = <String, String>{};
      final downloads = <String, String>{};
      final conflicts = <String>[];
      final emptySettings =
          book.categories.isEmpty && book.cards.isEmpty && book.accounts.isEmpty;
      for (final k in keys) {
        final b = base[k] ?? '', l = local[k] ?? '', r = remote[k] ?? '';
        switch (compare(
          b,
          l,
          r,
          localEmpty: k == settingsKey && emptySettings,
        )) {
          case Direction.none:
            _setBase(next, k, l);
          case Direction.upload:
            uploads[k] = l;
          case Direction.download:
            downloads[k] = r;
          case Direction.conflict:
            if (k == settingsKey && b.isEmpty && l.isNotEmpty && r.isNotEmpty) {
              final mergedSettings = mergeSettingsJson(l, r);
              if (mergedSettings != r) uploads[k] = mergedSettings;
              if (mergedSettings != l) downloads[k] = mergedSettings;
            } else {
              conflicts.add(k);
            }
        }
      }
      if (conflicts.isNotEmpty) {
        final remoteJson = jsonEncode(remote), localJson = jsonEncode(local);
        final resolved =
            resolution != null &&
            remoteJson == conflictRemote &&
            localJson == conflictLocal;
        if (!resolved) {
          conflictRemote = remoteJson;
          conflictLocal = localJson;
          store.status = SyncState.conflict;
          return;
        }
        for (final k in conflicts) {
          if (resolution == Resolution.device) {
            uploads[k] = local[k] ?? '';
          } else {
            downloads[k] = remote[k] ?? '';
          }
        }
      }
      for (final e in uploads.entries) {
        await _upload(e.key, e.value, remote[e.key] ?? '');
        _setBase(next, e.key, e.value);
      }
      if (downloads.isNotEmpty) {
        if (closed) return;
        final merged = Map.of(local);
        downloads.forEach((k, v) {
          if (v.isEmpty) {
            merged.remove(k);
          } else {
            merged[k] = v;
          }
        });
        if (!await store.accept(localRaw, joinLedger(merged))) {
          again = true;
          return;
        }
        downloads.forEach((k, v) => _setBase(next, k, v));
      }
      if (pending != null && !closed) await _clearRecords(pending);
      conflictRemote = null;
      conflictLocal = null;
      store.status = SyncState.saved;
    } catch (_) {
      if (!closed) store.status = SyncState.offline;
    } finally {
      await store.box.put('base', jsonEncode(next));
      busy = false;
      if (again && !closed) {
        again = false;
        unawaited(run());
      }
    }
  }
}
