import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../core/errors/app_exception.dart';
import '../models/auth_session.dart';
import '../repositories/auth_repository.dart';
import 'firebase_error_mapper.dart';

/// O Firebase persiste e restaura a sessão no armazenamento seguro da
/// plataforma; nada sensível é gravado no Hive.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;
  final StreamController<void> _expired = StreamController<void>.broadcast();
  bool _googleReady = false;

  static const String _googleClientId = String.fromEnvironment(
    'GOOGLE_CLIENT_ID',
  );
  static const String _googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    // Cliente OAuth Web do projeto Firebase bruci-edc57 (identificador público, não é segredo).
    defaultValue: '721493156271-jk60j4md10h7rocq1c05s3mhf5m17tno.apps.googleusercontent.com',
  );

  @override
  bool get isAvailable => true;

  @override
  AuthSession? get currentSession => _toSession(_auth.currentUser);

  @override
  Stream<AuthSession?> sessionChanges() =>
      _auth.authStateChanges().map(_toSession);

  @override
  Stream<void> sessionExpired() => _expired.stream;

  @override
  bool get supportsAppleSignIn =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.android);

  @override
  Future<AuthSession> signInWithGoogle() async {
    try {
      if (!_googleReady) {
        await GoogleSignIn.instance.initialize(
          clientId: _googleClientId.isEmpty ? null : _googleClientId,
          serverClientId: _googleServerClientId.isEmpty
              ? null
              : _googleServerClientId,
        );
        _googleReady = true;
      }
      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        throw const AppException(AppErrorCode.authProviderUnsupported);
      }
      final GoogleSignInAccount account = await GoogleSignIn.instance
          .authenticate();
      final String? idToken = account.authentication.idToken;
      if (idToken == null) {
        throw const AppException(
          AppErrorCode.authFailed,
          details: 'no id token',
        );
      }
      final UserCredential result = await _auth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
      return _toSession(result.user)!;
    } on GoogleSignInException catch (e) {
      throw AppException(
        e.code == GoogleSignInExceptionCode.canceled
            ? AppErrorCode.authCancelled
            : AppErrorCode.authFailed,
        details: e.code.name,
      );
    } on AppException {
      rethrow;
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<AuthSession> signInWithApple() async {
    try {
      final String rawNonce = _nonce();
      final String hashedNonce = sha256
          .convert(utf8.encode(rawNonce))
          .toString();
      final AuthorizationCredentialAppleID apple =
          await SignInWithApple.getAppleIDCredential(
            scopes: <AppleIDAuthorizationScopes>[
              AppleIDAuthorizationScopes.email,
              AppleIDAuthorizationScopes.fullName,
            ],
            nonce: hashedNonce,
          );
      final OAuthCredential credential = OAuthProvider('apple.com').credential(
        idToken: apple.identityToken,
        rawNonce: rawNonce,
        accessToken: apple.authorizationCode,
      );
      final UserCredential result = await _auth.signInWithCredential(
        credential,
      );
      final User? user = result.user;
      // A Apple retorna o nome apenas na primeira autorização.
      final String name = <String?>[
        apple.givenName,
        apple.familyName,
      ].whereType<String>().join(' ').trim();
      if (user != null && name.isNotEmpty && (user.displayName ?? '').isEmpty) {
        await user.updateDisplayName(name);
        await user.reload();
      }
      return _toSession(_auth.currentUser ?? user)!;
    } on SignInWithAppleAuthorizationException catch (e) {
      throw AppException(
        e.code == AuthorizationErrorCode.canceled
            ? AppErrorCode.authCancelled
            : AppErrorCode.authFailed,
        details: e.code.name,
      );
    } on SignInWithAppleNotSupportedException {
      throw const AppException(AppErrorCode.authProviderUnsupported);
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<AuthSession> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return _toSession(result.user)!;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        throw AppException(AppErrorCode.invalidCredentials, details: e.code);
      }
      throw FirebaseErrorMapper.map(e);
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<AuthSession> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential created = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final User? user = created.user;
      if (user != null && !user.emailVerified) {
        try {
          await user.sendEmailVerification();
        } on Object catch (e) {
          debugPrint('Email verification send failed: $e');
        }
      }
      return _toSession(user)!;
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      // Evita enumeração de contas cadastradas quando o e-mail não existe.
      if (e.code == 'user-not-found') return;
      throw FirebaseErrorMapper.map(e);
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> sendEmailVerification() async {
    final User? user = _auth.currentUser;
    if (user == null || user.emailVerified) return;
    try {
      await user.sendEmailVerification();
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<AuthSession?> reloadSession() async {
    final User? user = _auth.currentUser;
    if (user == null) return null;
    try {
      await user.reload();
      final User? refreshed = _auth.currentUser;
      if (refreshed != null && refreshed.emailVerified) {
        await refreshed.getIdToken(true);
      }
      return _toSession(refreshed);
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> validateSession() async {
    final User? user = _auth.currentUser;
    if (user == null) return;
    try {
      await user.getIdToken(true);
    } on FirebaseAuthException catch (e) {
      final AppException mapped = FirebaseErrorMapper.map(e);
      if (mapped.code == AppErrorCode.sessionExpired ||
          mapped.code == AppErrorCode.accountDisabled) {
        _expired.add(null);
        await signOut();
      }
      // Falhas de rede mantêm a sessão em cache (uso offline).
    }
  }

  @override
  Future<void> signOut() async {
    if (_googleReady) {
      try {
        await GoogleSignIn.instance.signOut();
      } on Object catch (e) {
        debugPrint('Google sign-out: $e');
      }
    }
    await _auth.signOut();
  }

  @override
  Future<void> deleteAccount() async {
    try {
      await _auth.currentUser?.delete();
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }

  AuthSession? _toSession(User? user) {
    if (user == null) return null;
    final Iterable<String> providers = user.providerData.map(
      (UserInfo i) => i.providerId,
    );
    final AuthProvider provider = providers.contains('apple.com')
        ? AuthProvider.apple
        : providers.contains('google.com')
        ? AuthProvider.google
        : providers.contains('password')
        ? AuthProvider.email
        : AuthProvider.unknown;
    return AuthSession(
      uid: user.uid,
      provider: provider,
      email: user.email,
      displayName: user.displayName,
      photoUrl: user.photoURL,
      emailVerified: provider != AuthProvider.email || user.emailVerified,
    );
  }

  String _nonce([int length = 32]) {
    const String charset =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final Random random = Random.secure();
    return List<String>.generate(
      length,
      (_) => charset[random.nextInt(charset.length)],
    ).join();
  }
}
