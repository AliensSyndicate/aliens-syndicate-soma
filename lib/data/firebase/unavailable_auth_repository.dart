import '../../core/errors/app_exception.dart';
import '../models/auth_session.dart';
import '../repositories/auth_repository.dart';

/// Used when Firebase could not start (no project configuration). Sign-in
/// attempts fail with a clear, translated error instead of crashing.
class UnavailableAuthRepository implements AuthRepository {
  const UnavailableAuthRepository();

  @override
  bool get isAvailable => false;

  @override
  AuthSession? get currentSession => null;

  @override
  Stream<AuthSession?> sessionChanges() => Stream<AuthSession?>.value(null);

  @override
  Stream<void> sessionExpired() => const Stream<void>.empty();

  @override
  bool get supportsAppleSignIn => true;

  @override
  Future<AuthSession> signInWithGoogle() => Future<AuthSession>.error(
    const AppException(AppErrorCode.backendUnavailable),
  );

  @override
  Future<AuthSession> signInWithApple() => Future<AuthSession>.error(
    const AppException(AppErrorCode.backendUnavailable),
  );

  @override
  Future<void> validateSession() async {}

  @override
  Future<void> signOut() async {}

  @override
  Future<void> deleteAccount() async {}
}
