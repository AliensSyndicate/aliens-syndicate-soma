import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/errors/app_exception.dart';
import '../../data/models/app_user.dart';
import '../../data/models/auth_session.dart';
import '../../data/models/group.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/cache_repository.dart';
import '../../data/repositories/group_repository.dart';
import '../../data/repositories/user_repository.dart';
import '../settings/settings_controller.dart';

enum SessionStage { signedOut, verifyEmail, profile, ready }

class SessionController extends ChangeNotifier {
  SessionController({
    required AuthRepository auth,
    required UserRepository users,
    required GroupRepository groups,
    required CacheRepository cache,
    required SettingsController settings,
  }) : _auth = auth,
       _users = users,
       _groups = groups,
       _cache = cache,
       _settings = settings {
    _settings.addListener(notifyListeners);
    _session = _auth.currentSession;
    if (_session != null) {
      _user = _cache.user(_session!.uid);
      final List<Group> cached = _cache.groups(_session!.uid);
      if (cached.isNotEmpty) _groupList = cached;
    }
  }

  final AuthRepository _auth;
  final UserRepository _users;
  final GroupRepository _groups;
  final CacheRepository _cache;
  final SettingsController _settings;

  StreamSubscription<AuthSession?>? _authSub;
  StreamSubscription<void>? _expiredSub;
  StreamSubscription<AppUser?>? _userSub;
  StreamSubscription<List<Group>>? _groupsSub;

  AuthSession? _session;
  AppUser? _user;
  List<Group> _groupList = const <Group>[];
  bool _userResolved = false;
  bool _groupsResolved = false;
  bool _busy = false;
  AuthProvider? _busyProvider;
  AppException? _error;
  bool _expiredNotice = false;

  AuthSession? get session => _session;
  AppUser? get user => _user;
  List<Group> get groups => _groupList;

  /// Falso só até a primeira resposta da lista de grupos (ou erro) e sem cache
  /// para mostrar: é quando as telas exibem skeleton em vez de "sem grupos".
  bool get groupsLoaded => _groupsResolved || _groupList.isNotEmpty;
  bool get busy => _busy;
  AuthProvider? get busyProvider => _busyProvider;
  AppException? get error => _error;
  bool get backendAvailable => _auth.isAvailable;
  bool get supportsApple => _auth.supportsAppleSignIn;

  /// Verdadeiro uma única vez após o provedor revogar a sessão.
  bool get showExpiredNotice => _expiredNotice;

  SessionStage get stage {
    if (_session == null) return SessionStage.signedOut;
    if (_session!.provider == AuthProvider.email && !_session!.emailVerified) {
      return SessionStage.verifyEmail;
    }
    if (_userResolved && (_user == null || !_user!.hasName)) {
      return SessionStage.profile;
    }
    return SessionStage.ready;
  }

  void start() {
    _authSub ??= _auth.sessionChanges().listen(_onSession);
    _expiredSub ??= _auth.sessionExpired().listen((_) {
      _expiredNotice = true;
      notifyListeners();
    });
    unawaited(_auth.validateSession());
  }

  void _onSession(AuthSession? session) {
    if (session != null &&
        session.uid == _session?.uid &&
        _userSub != null &&
        _groupsSub != null) {
      _session = session;
      notifyListeners();
      return;
    }
    final bool sameUid = session != null && session.uid == _session?.uid;
    _session = session;
    _userSub?.cancel();
    _userSub = null;
    _groupsSub?.cancel();
    _groupsSub = null;
    _userResolved = false;
    _groupsResolved = false;
    if (session == null) {
      _user = null;
      _groupList = const <Group>[];
    } else {
      if (!sameUid) {
        _user = _cache.user(session.uid);
        _groupList = _cache.groups(session.uid);
      } else {
        _user ??= _cache.user(session.uid);
        if (_groupList.isEmpty) _groupList = _cache.groups(session.uid);
      }
      _userSub = _users
          .watchUser(session.uid)
          .listen(
            (AppUser? user) {
              _user = user;
              _userResolved = true;
              if (user != null) unawaited(_cache.saveUser(user));
              notifyListeners();
            },
            onError: (Object e) {
              _userResolved = true;
              _error = e is AppException
                  ? e
                  : const AppException(AppErrorCode.network);
              notifyListeners();
            },
          );
      _groupsSub = _groups
          .watchGroups(session.uid)
          .listen(
            (List<Group> groups) {
              _groupList = groups;
              _groupsResolved = true;
              unawaited(_cache.saveGroups(session.uid, groups));
              notifyListeners();
            },
            onError: (Object e) {
              _groupsResolved = true;
              notifyListeners();
            },
          );
    }
    notifyListeners();
  }

  void acknowledgeExpiredNotice() {
    _expiredNotice = false;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  Future<void> signInWithGoogle() =>
      _run(_auth.signInWithGoogle, provider: AuthProvider.google);

  Future<void> signInWithApple() =>
      _run(_auth.signInWithApple, provider: AuthProvider.apple);

  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) => _runBool(
    () => _auth.signInWithEmail(email: email, password: password),
    provider: AuthProvider.email,
  );

  Future<bool> signUpWithEmail({
    required String email,
    required String password,
  }) => _runBool(
    () => _auth.signUpWithEmail(email: email, password: password),
    provider: AuthProvider.email,
  );

  Future<bool> sendPasswordResetEmail(String email) =>
      _runBool(() => _auth.sendPasswordResetEmail(email));

  Future<bool> sendEmailVerification() => _runBool(_auth.sendEmailVerification);

  Future<bool> checkEmailVerified() async {
    if (_busy) return false;
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      final AuthSession? refreshed = await _auth.reloadSession();
      if (refreshed != null) _session = refreshed;
      return _session?.emailVerified ?? false;
    } on AppException catch (e) {
      _error = e;
      return false;
    } on Object catch (e) {
      _error = AppException(AppErrorCode.unknown, details: '$e');
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Verificação silenciosa em segundo plano (retorno ao app ou polling) sem exibir loading nem erros.
  Future<bool> checkEmailVerifiedSilently() async {
    if (_busy || _session == null || _session!.emailVerified) {
      return _session?.emailVerified ?? false;
    }
    try {
      final AuthSession? refreshed = await _auth.reloadSession();
      if (refreshed != null && refreshed.emailVerified) {
        _session = refreshed;
        notifyListeners();
        return true;
      }
      return false;
    } on Object {
      return false;
    }
  }

  Future<bool> _runBool(
    Future<Object?> Function() action, {
    AuthProvider? provider,
  }) async {
    if (_busy) return false;
    _busy = true;
    _busyProvider = provider;
    _error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on AppException catch (e) {
      if (e.code != AppErrorCode.authCancelled) _error = e;
      return false;
    } on Object catch (e) {
      _error = AppException(AppErrorCode.unknown, details: '$e');
      return false;
    } finally {
      _busy = false;
      _busyProvider = null;
      notifyListeners();
    }
  }

  Future<void> _run(
    Future<Object?> Function() action, {
    AuthProvider? provider,
  }) async {
    if (_busy) return;
    _busy = true;
    _busyProvider = provider;
    _error = null;
    notifyListeners();
    try {
      await action();
    } on AppException catch (e) {
      if (e.code != AppErrorCode.authCancelled) _error = e;
    } on Object catch (e) {
      _error = AppException(AppErrorCode.unknown, details: '$e');
    } finally {
      _busy = false;
      _busyProvider = null;
      notifyListeners();
    }
  }

  (String, String) get suggestedName => _user != null
      ? (_user!.firstName, _user!.lastName)
      : (_session?.splitName ?? ('', ''));

  Future<bool> saveProfile({
    required String firstName,
    required String lastName,
  }) async {
    final AuthSession? s = _session;
    if (s == null) return false;
    final DateTime now = DateTime.now();
    final AppUser updated =
        (_user ??
                AppUser(
                  uid: s.uid,
                  firstName: '',
                  lastName: '',
                  email: s.email ?? '',
                  photoUrl: s.photoUrl,
                  createdAt: now,
                  updatedAt: now,
                ))
            .copyWith(
              firstName: firstName.trim(),
              lastName: lastName.trim(),
              updatedAt: now,
            );
    final bool ok = await _guard(() => _users.saveUser(updated));
    if (ok) {
      _user = updated;
      unawaited(_cache.saveUser(updated));
      await _syncProfileToGroups(updated);
      notifyListeners();
    }
    return ok;
  }

  Future<bool> savePhoto(Uint8List bytes) async {
    final AppUser? current = _user;
    if (current == null) return false;
    return _guard(() async {
      final String url = await _users.uploadPhoto(current.uid, bytes);
      final AppUser updated = current.copyWith(
        photoUrl: url,
        updatedAt: DateTime.now(),
      );
      await _users.saveUser(updated);
      _user = updated;
      unawaited(_cache.saveUser(updated));
      await _syncProfileToGroups(updated);
    });
  }

  Future<void> _syncProfileToGroups(AppUser user) async {
    for (final Group c in _groupList) {
      await _guard(() => _groups.updateMemberProfile(c.id, user));
    }
  }

  Future<bool> setActiveGroup(String groupId) async {
    final AppUser? current = _user;
    if (current == null) return false;
    _user = current.copyWith(activeGroupId: groupId);
    notifyListeners();
    await _settings.update((s) => s.copyWith(lastSeenGroupId: groupId));
    return _guard(() => _users.setActiveGroup(current.uid, groupId));
  }

  Future<void> completePermissionsPrimer() =>
      _settings.update((s) => s.copyWith(permissionsPrimerSeen: true));

  /// Chamado antes de encerrar a sessão, ainda autenticado (ex.: remover o
  /// registro de push do aparelho para que ele pare de receber avisos da conta).
  Future<void> Function(String uid)? beforeSignOut;

  Future<void> _prepareToLeave(String uid) async {
    try {
      await beforeSignOut?.call(uid);
    } on Object catch (e) {
      debugPrint('Before sign-out failed: $e');
    }
  }

  Future<void> signOut() async {
    final String? uid = _session?.uid;
    if (uid != null) await _prepareToLeave(uid);
    await _auth.signOut();
    await _cache.clear();
  }

  Future<bool> deleteAccount() async {
    final AuthSession? s = _session;
    if (s == null) return false;
    await _prepareToLeave(s.uid);
    return _guard(() async {
      for (final Group c in List<Group>.of(_groupList)) {
        await _groups.leaveGroup(c.id, s.uid);
      }
      await _users.deleteUserData(s.uid);
      await _auth.deleteAccount();
      await _cache.clear();
    });
  }

  Future<bool> _guard(Future<void> Function() action) async {
    try {
      await action();
      return true;
    } on AppException catch (e) {
      _error = e;
      notifyListeners();
      return false;
    } on Object catch (e) {
      _error = AppException(AppErrorCode.unknown, details: '$e');
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _settings.removeListener(notifyListeners);
    _authSub?.cancel();
    _expiredSub?.cancel();
    _userSub?.cancel();
    _groupsSub?.cancel();
    super.dispose();
  }
}
