import '../../core/errors/app_exception.dart';
import '../models/auth_session.dart';
import '../repositories/auth_repository.dart';

/// Usado quando o Firebase não pôde iniciar; tentativas de login falham com
/// erro claro em vez de quebrar o app.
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
  Future<AuthSession> signInWithEmail({
    required String email,
    required String password,
  }) => Future<AuthSession>.error(
    const AppException(AppErrorCode.backendUnavailable),
  );

  @override
  Future<AuthSession> signUpWithEmail({
    required String email,
    required String password,
  }) => Future<AuthSession>.error(
    const AppException(AppErrorCode.backendUnavailable),
  );

  @override
  Future<void> sendPasswordResetEmail(String email) => Future<void>.error(
    const AppException(AppErrorCode.backendUnavailable),
  );

  @override
  Future<void> sendEmailVerification() => Future<void>.error(
    const AppException(AppErrorCode.backendUnavailable),
  );

  @override
  Future<AuthSession?> reloadSession() async => null;

  @override
  Future<void> validateSession() async {}

  @override
  Future<void> signOut() async {}

  @override
  Future<void> deleteAccount() async {}
}
