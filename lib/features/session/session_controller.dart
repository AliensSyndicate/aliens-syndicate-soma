import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/errors/app_exception.dart';
import '../../data/models/app_user.dart';
import '../../data/models/auth_session.dart';
import '../../data/models/circle.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/cache_repository.dart';
import '../../data/repositories/circle_repository.dart';
import '../../data/repositories/user_repository.dart';
import '../settings/settings_controller.dart';

/// Where the person is in the app's lifecycle.
enum SessionStage { loading, signedOut, profile, circle, permissions, ready }

/// Authentication, profile and circle membership of the signed-in person.
class SessionController extends ChangeNotifier {
  SessionController({
    required AuthRepository auth,
    required UserRepository users,
    required CircleRepository circles,
    required CacheRepository cache,
    required SettingsController settings,
  })  : _auth = auth,
        _users = users,
        _circles = circles,
        _cache = cache,
        _settings = settings {
    _settings.addListener(notifyListeners);
  }

  final AuthRepository _auth;
  final UserRepository _users;
  final CircleRepository _circles;
  final CacheRepository _cache;
  final SettingsController _settings;

  StreamSubscription<AuthSession?>? _authSub;
  StreamSubscription<void>? _expiredSub;
  StreamSubscription<AppUser?>? _userSub;
  StreamSubscription<List<Circle>>? _circlesSub;

  AuthSession? _session;
  AppUser? _user;
  List<Circle> _circleList = const <Circle>[];
  bool _authResolved = false;
  bool _userResolved = false;
  bool _circlesResolved = false;
  bool _busy = false;
  AppException? _error;
  bool _expiredNotice = false;

  AuthSession? get session => _session;
  AppUser? get user => _user;
  List<Circle> get circles => _circleList;
  bool get busy => _busy;
  AppException? get error => _error;
  bool get backendAvailable => _auth.isAvailable;
  bool get supportsApple => _auth.supportsAppleSignIn;

  /// True once after the provider revoked the session.
  bool get showExpiredNotice => _expiredNotice;

  SessionStage get stage {
    if (!_authResolved) return SessionStage.loading;
    if (_session == null) return SessionStage.signedOut;
    if (!_userResolved || !_circlesResolved) return SessionStage.loading;
    if (_user == null || !_user!.hasName) return SessionStage.profile;
    if (_circleList.isEmpty) return SessionStage.circle;
    if (!_settings.value.permissionsPrimerSeen) return SessionStage.permissions;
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
    _authResolved = true;
    if (session?.uid == _session?.uid && session != null) {
      _session = session;
      notifyListeners();
      return;
    }
    _session = session;
    _userSub?.cancel();
    _circlesSub?.cancel();
    _user = null;
    _circleList = const <Circle>[];
    _userResolved = false;
    _circlesResolved = false;
    if (session != null) {
      final List<Circle> cached = _cache.circles(session.uid);
      if (cached.isNotEmpty) _circleList = cached;
      _userSub = _users.watchUser(session.uid).listen(
        (AppUser? user) {
          _user = user;
          _userResolved = true;
          notifyListeners();
        },
        onError: (Object e) {
          _userResolved = true;
          _error = e is AppException ? e : const AppException(AppErrorCode.network);
          notifyListeners();
        },
      );
      _circlesSub = _circles.watchCircles(session.uid).listen(
        (List<Circle> circles) {
          _circleList = circles;
          _circlesResolved = true;
          unawaited(_cache.saveCircles(session.uid, circles));
          notifyListeners();
        },
        onError: (Object e) {
          _circlesResolved = true;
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

  Future<void> signInWithGoogle() => _run(_auth.signInWithGoogle);

  Future<void> signInWithApple() => _run(_auth.signInWithApple);

  Future<void> _run(Future<Object?> Function() action) async {
    _busy = true;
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
      notifyListeners();
    }
  }

  /// Suggested first/last name from the sign-in provider.
  (String, String) get suggestedName =>
      _user != null ? (_user!.firstName, _user!.lastName) : (_session?.splitName ?? ('', ''));

  Future<bool> saveProfile({required String firstName, required String lastName}) async {
    final AuthSession? s = _session;
    if (s == null) return false;
    final DateTime now = DateTime.now();
    final AppUser updated = (_user ??
            AppUser(
              uid: s.uid,
              firstName: '',
              lastName: '',
              email: s.email ?? '',
              photoUrl: s.photoUrl,
              createdAt: now,
              updatedAt: now,
            ))
        .copyWith(firstName: firstName.trim(), lastName: lastName.trim(), updatedAt: now);
    final bool ok = await _guard(() => _users.saveUser(updated));
    if (ok) {
      _user = updated;
      await _syncProfileToCircles(updated);
      notifyListeners();
    }
    return ok;
  }

  Future<bool> savePhoto(Uint8List bytes) async {
    final AppUser? current = _user;
    if (current == null) return false;
    return _guard(() async {
      final String url = await _users.uploadPhoto(current.uid, bytes);
      final AppUser updated = current.copyWith(photoUrl: url, updatedAt: DateTime.now());
      await _users.saveUser(updated);
      _user = updated;
      await _syncProfileToCircles(updated);
    });
  }

  Future<void> _syncProfileToCircles(AppUser user) async {
    for (final Circle c in _circleList) {
      await _guard(() => _circles.updateMemberProfile(c.id, user));
    }
  }

  Future<bool> setActiveCircle(String circleId) async {
    final AppUser? current = _user;
    if (current == null) return false;
    _user = current.copyWith(activeCircleId: circleId);
    notifyListeners();
    await _settings.update((s) => s.copyWith(lastSeenCircleId: circleId));
    return _guard(() => _users.setActiveCircle(current.uid, circleId));
  }

  Future<void> completePermissionsPrimer() =>
      _settings.update((s) => s.copyWith(permissionsPrimerSeen: true));

  Future<void> signOut() async {
    await _auth.signOut();
    await _cache.clear();
  }

  /// Leaves every circle, removes stored data and deletes the account.
  Future<bool> deleteAccount() async {
    final AuthSession? s = _session;
    if (s == null) return false;
    return _guard(() async {
      for (final Circle c in List<Circle>.of(_circleList)) {
        try {
          await _circles.leaveCircle(c.id, s.uid);
        } on AppException catch (e) {
          if (e.code != AppErrorCode.lastAdmin) rethrow;
          final String successor = c.memberIds.firstWhere((String id) => id != s.uid);
          await _circles.setAdmin(c.id, successor, isAdmin: true);
          await _circles.leaveCircle(c.id, s.uid);
        }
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
    _circlesSub?.cancel();
    super.dispose();
  }
}
