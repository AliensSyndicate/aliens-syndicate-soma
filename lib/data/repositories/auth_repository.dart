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

  /// Força a renovação do token para detectar sessão expirada.
  Future<void> validateSession();

  Future<void> signOut();

  Future<void> deleteAccount();
}
