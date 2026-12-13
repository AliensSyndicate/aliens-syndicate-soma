import '../models/auth_session.dart';

/// Signs people in and out. Implementations: Firebase (production),
/// in-memory (tests and self-test).
abstract interface class AuthRepository {
  /// False when the backend could not be initialised (missing configuration).
  bool get isAvailable;

  AuthSession? get currentSession;

  /// Emits on sign-in, sign-out and session restoration.
  Stream<AuthSession?> sessionChanges();

  /// Emits when the stored session is no longer valid (token revoked,
  /// account disabled). The app signs out and tells the person.
  Stream<void> sessionExpired();

  bool get supportsAppleSignIn;

  Future<AuthSession> signInWithGoogle();

  Future<AuthSession> signInWithApple();

  /// Forces a token refresh to detect an expired session.
  Future<void> validateSession();

  Future<void> signOut();

  Future<void> deleteAccount();
}
