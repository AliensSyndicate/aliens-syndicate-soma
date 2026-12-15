import 'package:bruci/app/app_services.dart';
import 'package:bruci/app/bruci_app.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/l10n/generated/app_localizations.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/data/models/app_settings.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/features/auth/verify_email_screen.dart';
import 'package:bruci/features/auth/welcome_screen.dart';
import 'package:bruci/features/home/home_shell.dart';
import 'package:bruci/features/session/session_controller.dart';
import 'package:bruci/shared/widgets/loading_indicator.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

AppServices _services(MemoryBackends mem) => AppServices(
  mem.toBackends(),
  alertTexts: () =>
      LocalizedAlertTexts(lookupAppLocalizations(const Locale('en'))),
);

void main() {
  testWidgets(
    'signed-out bootstrap opens directly on WelcomeScreen on the first frame without loading',
    (WidgetTester tester) async {
      final AppServices app = _services(MemoryBackends());
      expect(app.session.stage, SessionStage.signedOut);

      await tester.pumpWidget(BruciApp(services: app));
      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.byType(LoadingIndicator), findsNothing);
      expect(find.byType(HomeShell), findsNothing);
      app.dispose();
    },
  );

  testWidgets(
    'signed-in bootstrap opens directly on HomeShell on the first frame without loading',
    (WidgetTester tester) async {
      final MemoryBackends mem = MemoryBackends(
        session: const AuthSession(uid: 'owner', provider: AuthProvider.google),
        settings: const AppSettings(permissionsPrimerSeen: true),
      );
      final DateTime now = DateTime.now();
      await mem.cache.saveUser(
        AppUser(
          uid: 'owner',
          firstName: 'Ana',
          lastName: 'Silva',
          email: 'ana@example.com',
          createdAt: now,
          updatedAt: now,
        ),
      );

      final AppServices app = _services(mem);
      expect(app.session.stage, SessionStage.ready);
      expect(app.session.user?.firstName, 'Ana');

      await tester.pumpWidget(BruciApp(services: app));
      expect(find.byType(HomeShell), findsOneWidget);
      expect(find.byType(WelcomeScreen), findsNothing);
      expect(find.byType(LoadingIndicator), findsNothing);
      app.dispose();
    },
  );

  testWidgets(
    'unverified email bootstrap opens directly on VerifyEmailScreen on the first frame',
    (WidgetTester tester) async {
      final MemoryBackends mem = MemoryBackends(
        session: const AuthSession(
          uid: 'owner',
          provider: AuthProvider.email,
          email: 'ana@example.com',
          emailVerified: false,
        ),
      );

      final AppServices app = _services(mem);
      expect(app.session.stage, SessionStage.verifyEmail);

      await tester.pumpWidget(BruciApp(services: app));
      expect(find.byType(VerifyEmailScreen), findsOneWidget);
      expect(find.byType(LoadingIndicator), findsNothing);
      app.dispose();
    },
  );
}
