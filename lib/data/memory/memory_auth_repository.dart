import 'dart:async';

import '../models/auth_session.dart';
import '../repositories/auth_repository.dart';

class MemoryAuthRepository implements AuthRepository {
  MemoryAuthRepository({AuthSession? initial, this.nextSession})
    : _session = initial;

  AuthSession? _session;

  /// Session returned by the next sign-in call.
  AuthSession? nextSession;
  final StreamController<AuthSession?> _changes =
      StreamController<AuthSession?>.broadcast();
  final StreamController<void> _expired = StreamController<void>.broadcast();

  @override
  bool get isAvailable => true;

  @override
  AuthSession? get currentSession => _session;

  @override
  Stream<AuthSession?> sessionChanges() async* {
    yield _session;
    yield* _changes.stream;
  }

  @override
  Stream<void> sessionExpired() => _expired.stream;

  @override
  bool get supportsAppleSignIn => true;

  Future<AuthSession> _signIn(AuthProvider provider) async {
    final AuthSession session =
        nextSession ??
        AuthSession(
          uid: 'memory-user',
          provider: provider,
          email: 'person@example.com',
        );
    _session = session;
    _changes.add(session);
    return session;
  }

  @override
  Future<AuthSession> signInWithGoogle() => _signIn(AuthProvider.google);

  @override
  Future<AuthSession> signInWithApple() => _signIn(AuthProvider.apple);

  @override
  Future<void> validateSession() async {}

  /// Simulates the provider revoking the session (tests only).
  void expire() {
    _expired.add(null);
    _session = null;
    _changes.add(null);
  }

  @override
  Future<void> signOut() async {
    _session = null;
    _changes.add(null);
  }

  @override
  Future<void> deleteAccount() => signOut();
}
