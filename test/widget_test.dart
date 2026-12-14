import 'package:bruci/app/app_services.dart';
import 'package:bruci/app/bruci_app.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/l10n/generated/app_localizations.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/data/models/app_settings.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/data/models/member_role.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

AppServices _services(MemoryBackends mem) => AppServices(
  mem.toBackends(),
  alertTexts: () =>
      LocalizedAlertTexts(lookupAppLocalizations(const Locale('en'))),
);

void main() {
  testWidgets(
    'signed-out people see the welcome screen with Google and Apple',
    (WidgetTester tester) async {
      final AppServices app = _services(MemoryBackends())..start();
      await tester.pumpWidget(BruciApp(services: app));
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        find.byKey(const ValueKey<String>('sign-in-google')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('sign-in-apple')),
        findsOneWidget,
      );
      expect(find.text('Continue with Google'), findsOneWidget);
      app.dispose();
    },
  );

  testWidgets(
    'signed-in person lands on the map with tabs, sheet and settings',
    (WidgetTester tester) async {
      final MemoryBackends mem = MemoryBackends(
        session: const AuthSession(uid: 'owner', provider: AuthProvider.google),
        settings: const AppSettings(permissionsPrimerSeen: true),
      );
      final DateTime now = DateTime.now();
      await mem.users.saveUser(
        AppUser(
          uid: 'owner',
          firstName: 'Ana',
          lastName: 'Silva',
          email: 'ana@example.com',
          createdAt: now,
          updatedAt: now,
        ),
      );
      final AppServices app = _services(mem)..start();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await app.circles.createCircle('Family', MemberRole.mom);
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await tester.pumpWidget(BruciApp(services: app));
      await tester.pump(const Duration(milliseconds: 500));

      expect(
        find.byKey(const ValueKey<String>('profile-avatar')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('people-row-owner')),
        findsOneWidget,
      );
      expect(find.text('Family'), findsWidgets);

      await tester.tap(find.byKey(const ValueKey<String>('home-search')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byKey(const ValueKey<String>('map-search-sheet')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('map-search-input')), findsOneWidget);
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      await tester.tap(find.byKey(const ValueKey<String>('profile-avatar')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Settings'), findsWidgets);
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // The sheet opens closed (one row): expanding it fully makes its tabs
      // exist.
      app.home.requestExpandSheet();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('sheet-places')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey<String>('add-place')), findsOneWidget);

      app.dispose();
    },
  );
}
