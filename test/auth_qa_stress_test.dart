import 'dart:async';

import 'package:bruci/app/app_root.dart';
import 'package:bruci/app/app_scope.dart';
import 'package:bruci/app/app_services.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/design/app_theme.dart';
import 'package:bruci/core/errors/app_exception.dart';
import 'package:bruci/core/l10n/l10n.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/core/navigation/app_router.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/data/repositories/auth_repository.dart';
import 'package:bruci/features/auth/email_auth_screen.dart';
import 'package:bruci/features/auth/verify_email_screen.dart';
import 'package:bruci/features/auth/welcome_screen.dart';
import 'package:bruci/features/session/session_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// AuthRepository fake configurável para testes de estresse, falhas e concorrência.
class _FaultyAuthRepository implements AuthRepository {
  _FaultyAuthRepository({this.appleSupported = true});

  bool appleSupported;
  bool available = true;
  AuthSession? _session;
  final StreamController<AuthSession?> _changes =
      StreamController<AuthSession?>.broadcast();
  final StreamController<void> _expired = StreamController<void>.broadcast();

  int googleCalls = 0;
  int appleCalls = 0;
  int emailSignInCalls = 0;
  int emailSignUpCalls = 0;
  int resetCalls = 0;
  int verifySendCalls = 0;
  int reloadCalls = 0;
  String? lastEmail;

  AppException? googleError;
  AppException? appleError;
  AppException? emailSignInError;
  AppException? emailSignUpError;
  AppException? resetError;
  AppException? verifySendError;

  bool emailVerifiedOnSignIn = true;
  bool emailVerifiedOnReload = true;

  Completer<AuthSession>? pendingGoogle;
  Completer<AuthSession>? pendingEmailSignIn;

  @override
  bool get isAvailable => available;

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
  bool get supportsAppleSignIn => appleSupported;

  @override
  Future<AuthSession> signInWithGoogle() async {
    googleCalls++;
    if (pendingGoogle != null) {
      final AuthSession s = await pendingGoogle!.future;
      _session = s;
      _changes.add(s);
      return s;
    }
    if (googleError != null) throw googleError!;
    const AuthSession s = AuthSession(
      uid: 'google-uid',
      provider: AuthProvider.google,
      email: 'g@bruci.app',
      displayName: 'Google User',
    );
    _session = s;
    _changes.add(s);
    return s;
  }

  @override
  Future<AuthSession> signInWithApple() async {
    appleCalls++;
    if (appleError != null) throw appleError!;
    const AuthSession s = AuthSession(
      uid: 'apple-uid',
      provider: AuthProvider.apple,
      email: 'a@bruci.app',
      displayName: 'Apple User',
    );
    _session = s;
    _changes.add(s);
    return s;
  }

  @override
  Future<AuthSession> signInWithEmail({
    required String email,
    required String password,
  }) async {
    emailSignInCalls++;
    lastEmail = email;
    if (pendingEmailSignIn != null) {
      final AuthSession s = await pendingEmailSignIn!.future;
      _session = s;
      _changes.add(s);
      return s;
    }
    if (emailSignInError != null) throw emailSignInError!;
    final AuthSession s = AuthSession(
      uid: 'email-uid',
      provider: AuthProvider.email,
      email: email.trim(),
      emailVerified: emailVerifiedOnSignIn,
    );
    _session = s;
    _changes.add(s);
    return s;
  }

  @override
  Future<AuthSession> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    emailSignUpCalls++;
    lastEmail = email;
    if (emailSignUpError != null) throw emailSignUpError!;
    verifySendCalls++;
    final AuthSession s = AuthSession(
      uid: 'new-email-uid',
      provider: AuthProvider.email,
      email: email.trim(),
      emailVerified: false,
    );
    _session = s;
    _changes.add(s);
    return s;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    resetCalls++;
    lastEmail = email;
    if (resetError != null) throw resetError!;
  }

  @override
  Future<void> sendEmailVerification() async {
    verifySendCalls++;
    if (verifySendError != null) throw verifySendError!;
  }

  @override
  Future<AuthSession?> reloadSession() async {
    reloadCalls++;
    final AuthSession? cur = _session;
    if (cur == null) return null;
    final AuthSession updated = AuthSession(
      uid: cur.uid,
      provider: cur.provider,
      email: cur.email,
      displayName: cur.displayName,
      photoUrl: cur.photoUrl,
      emailVerified: emailVerifiedOnReload,
    );
    _session = updated;
    _changes.add(updated);
    return updated;
  }

  @override
  Future<void> validateSession() async {}

  @override
  Future<void> signOut() async {
    _session = null;
    _changes.add(null);
  }

  @override
  Future<void> deleteAccount() => signOut();
}

AppServices _buildServices(_FaultyAuthRepository auth) {
  final MemoryBackends mem = MemoryBackends();
  final AppBackends base = mem.toBackends();
  final AppBackends custom = AppBackends(
    auth: auth,
    users: base.users,
    groups: base.groups,
    connections: base.connections,
    privacy: base.privacy,
    invites: base.invites,
    subscriptions: base.subscriptions,
    billing: base.billing,
    places: base.places,
    history: base.history,
    follows: base.follows,
    events: base.events,
    settings: base.settings,
    pending: base.pending,
    cache: base.cache,
    location: base.location,
    battery: base.battery,
    geocoding: base.geocoding,
    notifications: base.notifications,
    push: base.push,
    permissions: base.permissions,
    actions: base.actions,
    photos: base.photos,
  );
  return AppServices(
    custom,
    alertTexts: () =>
        LocalizedAlertTexts(lookupAppLocalizations(const Locale('en'))),
  );
}

Widget _buildApp(AppServices services) => AppScope(
  services: services,
  child: MaterialApp(
    theme: AppTheme.light(),
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    onGenerateRoute: AppRouter.onGenerateRoute,
    home: const AppRoot(),
  ),
);

void main() {
  group('QA: Google Sign-In', () {
    testWidgets('happy path signs in and advances to profile onboarding', (
      WidgetTester tester,
    ) async {
      final _FaultyAuthRepository auth = _FaultyAuthRepository();
      final AppServices services = _buildServices(auth);
      addTearDown(services.dispose);
      services.session.start();

      await tester.pumpWidget(_buildApp(services));
      await tester.pumpAndSettle();

      expect(find.byType(WelcomeScreen), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('sign-in-google')));
      await tester.pumpAndSettle();

      expect(auth.googleCalls, 1);
      expect(services.session.session?.provider, AuthProvider.google);
      expect(services.session.stage, SessionStage.profile);
    });

    testWidgets('cancel is silent; network error shows banner and recovers on retry', (
      WidgetTester tester,
    ) async {
      final _FaultyAuthRepository auth = _FaultyAuthRepository()
        ..googleError = const AppException(AppErrorCode.authCancelled);
      final AppServices services = _buildServices(auth);
      addTearDown(services.dispose);
      services.session.start();

      await tester.pumpWidget(_buildApp(services));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('sign-in-google')));
      await tester.pumpAndSettle();
      expect(services.session.error, isNull);

      auth.googleError = const AppException(AppErrorCode.network);
      await tester.tap(find.byKey(const ValueKey<String>('sign-in-google')));
      await tester.pumpAndSettle();
      expect(services.session.error?.code, AppErrorCode.network);

      auth.googleError = null;
      await tester.tap(find.byKey(const ValueKey<String>('sign-in-google')));
      await tester.pumpAndSettle();
      expect(services.session.error, isNull);
      expect(services.session.stage, SessionStage.profile);
    });

    testWidgets('concurrent double-tap does not fire duplicate Google calls', (
      WidgetTester tester,
    ) async {
      final _FaultyAuthRepository auth = _FaultyAuthRepository()
        ..pendingGoogle = Completer<AuthSession>();
      final AppServices services = _buildServices(auth);
      addTearDown(services.dispose);
      services.session.start();

      await tester.pumpWidget(_buildApp(services));
      await tester.pumpAndSettle();

      final Future<void> f1 = services.session.signInWithGoogle();
      final Future<void> f2 = services.session.signInWithGoogle();
      final Future<void> f3 = services.session.signInWithApple();
      await tester.pump();

      expect(auth.googleCalls, 1);
      expect(auth.appleCalls, 0);

      auth.pendingGoogle!.complete(
        const AuthSession(
          uid: 'g1',
          provider: AuthProvider.google,
          email: 'g@bruci.app',
        ),
      );
      await Future.wait(<Future<void>>[f1, f2, f3]);
      await tester.pumpAndSettle();
      expect(services.session.busy, isFalse);
    });
  });

  group('QA: Apple Sign-In', () {
    testWidgets('happy path, unsupported hiding, and cancel/error handling', (
      WidgetTester tester,
    ) async {
      final _FaultyAuthRepository auth = _FaultyAuthRepository(
        appleSupported: false,
      );
      final AppServices services = _buildServices(auth);
      addTearDown(services.dispose);
      services.session.start();

      await tester.pumpWidget(_buildApp(services));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('sign-in-apple')), findsNothing);

      auth.appleSupported = true;
      final AppServices services2 = _buildServices(auth);
      addTearDown(services2.dispose);
      services2.session.start();

      await tester.pumpWidget(_buildApp(services2));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('sign-in-apple')),
        findsOneWidget,
      );

      auth.appleError = const AppException(AppErrorCode.authCancelled);
      await tester.tap(find.byKey(const ValueKey<String>('sign-in-apple')));
      await tester.pumpAndSettle();
      expect(services2.session.error, isNull);

      auth.appleError = const AppException(AppErrorCode.accountDisabled);
      await tester.tap(find.byKey(const ValueKey<String>('sign-in-apple')));
      await tester.pumpAndSettle();
      expect(services2.session.error?.code, AppErrorCode.accountDisabled);

      auth.appleError = null;
      await tester.tap(find.byKey(const ValueKey<String>('sign-in-apple')));
      await tester.pumpAndSettle();
      expect(services2.session.session?.provider, AuthProvider.apple);
      expect(services2.session.stage, SessionStage.profile);
    });
  });

  group('QA: Email Sign-In', () {
    testWidgets('validates invalid emails, wrong credentials, unverified redirect, and verified sign-in', (
      WidgetTester tester,
    ) async {
      final _FaultyAuthRepository auth = _FaultyAuthRepository();
      final AppServices services = _buildServices(auth);
      addTearDown(services.dispose);
      services.session.start();

      await tester.pumpWidget(_buildApp(services));
      await tester.pumpAndSettle();

      // Navega do WelcomeScreen para EmailAuthScreen pelo link "email".
      await tester.tap(find.byKey(const ValueKey<String>('open-email-auth')));
      await tester.pumpAndSettle();
      expect(find.byType(EmailAuthScreen), findsOneWidget);

      // Testa e-mails inválidos variados.
      for (final String bad in <String>['', 'abc', 'a@b', 'a@b.', 'a b@c.com']) {
        await tester.enterText(
          find.byKey(const ValueKey<String>('email-field')),
          bad,
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('password-field')),
          '123456',
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('email-auth-submit')),
        );
        await tester.pump();
        expect(find.text('Enter a valid email address'), findsOneWidget);
        expect(auth.emailSignInCalls, 0);
      }

      // Testa erro de credenciais inválidas (não deve fechar a tela).
      auth.emailSignInError = const AppException(
        AppErrorCode.invalidCredentials,
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('email-field')),
        '  qa@bruci.app  ',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('password-field')),
        'wrongpass',
      );
      await tester.tap(find.byKey(const ValueKey<String>('email-auth-submit')));
      await tester.pumpAndSettle();

      expect(auth.emailSignInCalls, 1);
      expect(auth.lastEmail, 'qa@bruci.app');
      expect(find.byType(EmailAuthScreen), findsOneWidget);
      expect(find.text('Incorrect email or password.'), findsOneWidget);

      // Login com e-mail não verificado -> fecha EmailAuthScreen e cai na VerifyEmailScreen.
      auth.emailSignInError = null;
      auth.emailVerifiedOnSignIn = false;
      await tester.tap(find.byKey(const ValueKey<String>('email-auth-submit')));
      await tester.pumpAndSettle();

      expect(find.byType(EmailAuthScreen), findsNothing);
      expect(find.byType(VerifyEmailScreen), findsOneWidget);
      expect(services.session.stage, SessionStage.verifyEmail);

      // Sai para testar login com e-mail verificado.
      await tester.tap(
        find.byKey(const ValueKey<String>('verify-email-sign-out')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(WelcomeScreen), findsOneWidget);

      auth.emailVerifiedOnSignIn = true;
      await tester.tap(find.byKey(const ValueKey<String>('open-email-auth')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('email-field')),
        'verified@bruci.app',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('password-field')),
        'StrongPass1',
      );
      await tester.tap(find.byKey(const ValueKey<String>('email-auth-submit')));
      await tester.pumpAndSettle();

      expect(services.session.stage, SessionStage.profile);
    });

    testWidgets('stale error does not leak between WelcomeScreen and EmailAuthScreen', (
      WidgetTester tester,
    ) async {
      final _FaultyAuthRepository auth = _FaultyAuthRepository()
        ..googleError = const AppException(AppErrorCode.network);
      final AppServices services = _buildServices(auth);
      addTearDown(services.dispose);
      services.session.start();

      await tester.pumpWidget(_buildApp(services));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('sign-in-google')));
      await tester.pumpAndSettle();
      expect(services.session.error?.code, AppErrorCode.network);

      // Ao abrir EmailAuthScreen, o erro anterior do Google deve ser limpo.
      await tester.tap(find.byKey(const ValueKey<String>('open-email-auth')));
      await tester.pumpAndSettle();
      expect(services.session.error, isNull);
    });
  });

  group('QA: Email Registration + Verification', () {
    testWidgets('full sign-up, duplicate email error, and VerifyEmailScreen cooldown & completion', (
      WidgetTester tester,
    ) async {
      final _FaultyAuthRepository auth = _FaultyAuthRepository();
      final AppServices services = _buildServices(auth);
      addTearDown(services.dispose);
      services.session.start();

      await tester.pumpWidget(_buildApp(services));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('open-email-auth')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('email-tab-sign-up')));
      await tester.pumpAndSettle();

      // Testa cada requisito de senha individualmente.
      for (final String badPass in <String>[
        'Short1a', // 7 chars
        'lowercase1', // sem maiúscula
        'UPPERCASE1', // sem minúscula
        'NoNumbersA', // sem número
      ]) {
        await tester.enterText(
          find.byKey(const ValueKey<String>('email-field')),
          'new@bruci.app',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('password-field')),
          badPass,
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('confirm-password-field')),
          badPass,
        );
        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('email-auth-submit')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('email-auth-submit')),
        );
        await tester.pump();
        expect(
          find.text('Password must meet all requirements above'),
          findsOneWidget,
        );
        expect(auth.emailSignUpCalls, 0);
      }

      // E-mail já cadastrado.
      auth.emailSignUpError = const AppException(
        AppErrorCode.emailAlreadyInUse,
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('password-field')),
        'Abcdefg1',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('confirm-password-field')),
        'Abcdefg1',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('accept-terms-checkbox')),
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('email-auth-submit')));
      await tester.pumpAndSettle();
      expect(
        find.text('This email is already registered. Try signing in instead.'),
        findsOneWidget,
      );

      // Cadastro com sucesso -> VerifyEmailScreen.
      auth.emailSignUpError = null;
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('email-auth-submit')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('email-auth-submit')));
      await tester.pumpAndSettle();
      expect(find.byType(VerifyEmailScreen), findsOneWidget);
      expect(auth.verifySendCalls, 1);

      // Usuário clica "Já verifiquei" antes de confirmar no e-mail.
      auth.emailVerifiedOnReload = false;
      await tester.tap(
        find.byKey(const ValueKey<String>('verify-email-check')),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Your email is not verified yet. Open the link we sent and try again.',
        ),
        findsOneWidget,
      );

      // Reenvio inicia cooldown de 60s e bloqueia cliques repetidos.
      await tester.tap(
        find.byKey(const ValueKey<String>('verify-email-resend')),
      );
      await tester.pump();
      expect(auth.verifySendCalls, 2);
      expect(find.text('Resend in 60s'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('verify-email-resend')),
      );
      await tester.pump();
      expect(auth.verifySendCalls, 2);

      // Após confirmar no e-mail -> avança para onboarding de perfil.
      auth.emailVerifiedOnReload = true;
      await tester.tap(
        find.byKey(const ValueKey<String>('verify-email-check')),
      );
      await tester.pumpAndSettle();
      expect(services.session.stage, SessionStage.profile);
    });
  });

  group('QA: Forgot Password', () {
    testWidgets('validates email, handles errors, and shows confirmation on success', (
      WidgetTester tester,
    ) async {
      final _FaultyAuthRepository auth = _FaultyAuthRepository();
      final AppServices services = _buildServices(auth);
      addTearDown(services.dispose);
      services.session.start();

      await tester.pumpWidget(_buildApp(services));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('open-email-auth')));
      await tester.pumpAndSettle();

      // Sem e-mail -> erro inline, sem chamar backend.
      await tester.tap(find.byKey(const ValueKey<String>('forgot-password')));
      await tester.pump();
      expect(find.text('Enter a valid email address'), findsOneWidget);
      expect(auth.resetCalls, 0);

      // Erro de rate-limit -> mostra banner de erro, sem mensagem falsa de sucesso.
      auth.resetError = const AppException(AppErrorCode.tooManyRequests);
      await tester.enterText(
        find.byKey(const ValueKey<String>('email-field')),
        'reset@bruci.app',
      );
      await tester.tap(find.byKey(const ValueKey<String>('forgot-password')));
      await tester.pumpAndSettle();
      expect(auth.resetCalls, 1);
      expect(
        find.text('Too many attempts. Please wait a moment and try again.'),
        findsOneWidget,
      );
      expect(
        find.text('We sent a password reset link to your email.'),
        findsNothing,
      );

      // Sucesso -> exibe confirmação.
      auth.resetError = null;
      await tester.tap(find.byKey(const ValueKey<String>('forgot-password')));
      await tester.pumpAndSettle();
      expect(auth.resetCalls, 2);
      expect(
        find.text('We sent a password reset link to your email.'),
        findsOneWidget,
      );
    });
  });
}
