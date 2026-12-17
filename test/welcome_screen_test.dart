import 'package:bruci/app/app_scope.dart';
import 'package:bruci/app/app_services.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/design/app_theme.dart';
import 'package:bruci/core/l10n/l10n.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/core/navigation/app_routes.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/features/auth/email_auth_screen.dart';
import 'package:bruci/features/auth/legal_document_screen.dart';
import 'package:bruci/features/auth/verify_email_screen.dart';
import 'package:bruci/features/auth/welcome_screen.dart';
import 'package:bruci/features/session/session_controller.dart';
import 'package:bruci/shared/widgets/app_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

AppServices _buildSignedOutServices(MemoryBackends mem) => AppServices(
  mem.toBackends(),
  alertTexts: () =>
      LocalizedAlertTexts(lookupAppLocalizations(const Locale('en'))),
);

void main() {
  testWidgets(
    'WelcomeScreen renders map, glass, brand, providers, email link, and legal links',
    (WidgetTester tester) async {
      final MemoryBackends mem = MemoryBackends();
      final AppServices services = _buildSignedOutServices(mem);
      addTearDown(services.dispose);
      services.session.start();

      LegalDocumentArgs? openedLegal;
      bool openedEmailAuth = false;

      await tester.pumpWidget(
        AppScope(
          services: services,
          child: MaterialApp(
            theme: AppTheme.light(),
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            onGenerateRoute: (RouteSettings settings) {
              if (settings.name == AppRoutes.emailAuth) {
                openedEmailAuth = true;
                return MaterialPageRoute<void>(
                  builder: (_) => const Scaffold(body: Text('email-auth-stub')),
                );
              }
              if (settings.name == AppRoutes.legalDocument &&
                  settings.arguments is LegalDocumentArgs) {
                openedLegal = settings.arguments! as LegalDocumentArgs;
                return MaterialPageRoute<void>(
                  builder: (_) => const Scaffold(body: Text('legal-stub')),
                );
              }
              return null;
            },
            home: const WelcomeScreen(),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(Image), findsNWidgets(2));
      expect(find.byType(ShaderMask), findsOneWidget);
      expect(find.byType(ImageFiltered), findsOneWidget);
      expect(find.bySemanticsLabel('Bruci'), findsOneWidget);
      final AppButton googleBtn = tester.widget<AppButton>(
        find.byKey(const ValueKey<String>('sign-in-google')),
      );
      final AppButton appleBtn = tester.widget<AppButton>(
        find.byKey(const ValueKey<String>('sign-in-apple')),
      );
      expect(googleBtn.icon, isNull);
      expect(appleBtn.icon, isNull);
      expect(
        find.byKey(const ValueKey<String>('open-email-auth')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey<String>('open-email-auth')));
      await tester.pumpAndSettle();
      expect(openedEmailAuth, isTrue);

      Navigator.of(tester.element(find.text('email-auth-stub'))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('open-terms')));
      await tester.pumpAndSettle();
      expect(openedLegal?.url, LegalUrls.terms);

      Navigator.of(tester.element(find.text('legal-stub'))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('open-privacy')));
      await tester.pumpAndSettle();
      expect(openedLegal?.url, LegalUrls.privacy);
    },
  );

  testWidgets(
    'EmailAuthScreen enforces password verification rules, reset, and email sign-up',
    (WidgetTester tester) async {
      final MemoryBackends mem = MemoryBackends();
      final AppServices services = _buildSignedOutServices(mem);
      addTearDown(services.dispose);
      services.session.start();

      await tester.pumpWidget(
        AppScope(
          services: services,
          child: MaterialApp(
            theme: AppTheme.light(),
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const EmailAuthScreen(),
          ),
        ),
      );
      await tester.pump();

      // Testa recuperação de senha.
      await tester.enterText(
        find.byKey(const ValueKey<String>('email-field')),
        'user@bruci.app',
      );
      await tester.tap(find.byKey(const ValueKey<String>('forgot-password')));
      await tester.pump();
      expect(mem.auth.passwordResetSent, isTrue);
      expect(
        find.text('We sent a password reset link to your email.'),
        findsOneWidget,
      );

      // Troca para Criar conta e valida senha forte + confirmação + termos.
      await tester.tap(find.byKey(const ValueKey<String>('email-tab-sign-up')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey<String>('password-field')),
        'weak',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('confirm-password-field')),
        'different',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('email-auth-submit')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('email-auth-submit')));
      await tester.pump();

      expect(
        find.text('Password must meet all requirements above'),
        findsOneWidget,
      );
      expect(find.text('Passwords do not match'), findsOneWidget);
      expect(
        find.text('Accept the Terms of Use and Privacy Policy to continue'),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const ValueKey<String>('password-field')),
        'StrongPass1',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('confirm-password-field')),
        'StrongPass1',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('accept-terms-checkbox')),
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('email-auth-submit')));
      await tester.pump();

      expect(services.session.session?.provider, AuthProvider.email);
      expect(services.session.session?.emailVerified, isFalse);
      expect(services.session.stage, SessionStage.verifyEmail);
      expect(mem.auth.verificationSent, isTrue);
    },
  );

  testWidgets('VerifyEmailScreen reloads verification status and advances stage', (
    WidgetTester tester,
  ) async {
    final MemoryBackends mem = MemoryBackends();
    final AppServices services = _buildSignedOutServices(mem);
    addTearDown(services.dispose);
    services.session.start();

    await services.session.signUpWithEmail(
      email: 'new@bruci.app',
      password: 'StrongPass1',
    );
    expect(services.session.stage, SessionStage.verifyEmail);

    await tester.pumpWidget(
      AppScope(
        services: services,
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const VerifyEmailScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Verify your email'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('verify-email-check')));
    await tester.pump();

    expect(services.session.session?.emailVerified, isTrue);
  });
}
