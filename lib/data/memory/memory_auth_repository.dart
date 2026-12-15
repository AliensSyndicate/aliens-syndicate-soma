import 'dart:async';

import '../models/auth_session.dart';
import '../repositories/auth_repository.dart';

class MemoryAuthRepository implements AuthRepository {
  MemoryAuthRepository({AuthSession? initial, this.nextSession})
    : _session = initial;

  AuthSession? _session;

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

  bool verificationSent = false;
  bool passwordResetSent = false;

  @override
  Future<AuthSession> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final AuthSession session =
        nextSession ??
        AuthSession(
          uid: 'memory-user',
          provider: AuthProvider.email,
          email: email.trim(),
          emailVerified: true,
        );
    _session = session;
    _changes.add(session);
    return session;
  }

  @override
  Future<AuthSession> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    verificationSent = true;
    final AuthSession session =
        nextSession ??
        AuthSession(
          uid: 'memory-user',
          provider: AuthProvider.email,
          email: email.trim(),
          emailVerified: false,
        );
    _session = session;
    _changes.add(session);
    return session;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    passwordResetSent = true;
  }

  @override
  Future<void> sendEmailVerification() async {
    verificationSent = true;
  }

  @override
  Future<AuthSession?> reloadSession() async {
    final AuthSession? current = _session;
    if (current == null) return null;
    final AuthSession verified = AuthSession(
      uid: current.uid,
      provider: current.provider,
      email: current.email,
      displayName: current.displayName,
      photoUrl: current.photoUrl,
      emailVerified: true,
    );
    _session = verified;
    _changes.add(verified);
    return verified;
  }

  @override
  Future<void> validateSession() async {}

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
