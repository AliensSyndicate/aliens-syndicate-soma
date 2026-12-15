import '../models/auth_session.dart';

abstract interface class AuthRepository {
  /// Falso quando o backend não pôde ser inicializado (ex.: configuração ausente).
  bool get isAvailable;

  AuthSession? get currentSession;

  Stream<AuthSession?> sessionChanges();

  /// Emite quando a sessão salva é invalidada (token revogado ou conta desativada).
  Stream<void> sessionExpired();

  bool get supportsAppleSignIn;

  Future<AuthSession> signInWithGoogle();

  Future<AuthSession> signInWithApple();

  Future<AuthSession> signInWithEmail({
    required String email,
    required String password,
  });

  Future<AuthSession> signUpWithEmail({
    required String email,
    required String password,
  });

  Future<void> sendPasswordResetEmail(String email);

  Future<void> sendEmailVerification();

  Future<AuthSession?> reloadSession();

  /// Força a renovação do token para detectar sessão expirada.
  Future<void> validateSession();

  Future<void> signOut();

  Future<void> deleteAccount();
}
