import 'package:bruci/app/app_services.dart';
import 'package:bruci/app/bruci_app.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/l10n/generated/app_localizations.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/data/models/app_settings.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/data/models/group.dart';
import 'package:bruci/data/models/group_event.dart';
import 'package:bruci/features/home/home_controller.dart';
import 'package:bruci/shared/widgets/app_navigation.dart';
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
        final Group family = await app.groups.createGroup('Family');
        await mem.events.addEvent(
          GroupEvent(
            id: 'real-checkin',
            groupId: family.id,
            type: GroupEventType.checkIn,
            actorUid: 'other',
            actorName: 'Marina Costa',
            placeName: 'Parque',
            groupName: 'Family',
            createdAt: DateTime.now(),
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await tester.pumpWidget(BruciApp(services: app));
      await tester.pump(const Duration(milliseconds: 500));

      expect(
        find.byKey(const ValueKey<String>('nav-notifications')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('closed-member-owner')),
        findsOneWidget,
      );
      expect(find.text('Family'), findsWidgets);
      // A Home não exibe o selo de atribuição do Mapbox.
      expect(
        find.byKey(const ValueKey<String>('map-attribution')),
        findsNothing,
      );

      await tester.tap(find.byKey(const ValueKey<String>('home-search')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        find.byKey(const ValueKey<String>('map-search-sheet')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('map-search-input')),
        findsOneWidget,
      );
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // The unread check-in already raised the badge.
      expect(find.byKey(const ValueKey<String>('nav-badge')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('nav-notifications')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Notifications'), findsWidgets);
      // Notificações é uma aba: o menu principal continua na tela.
      expect(app.home.tab, HomeTab.notifications);
      expect(find.byType(AppNavigation), findsOneWidget);
      expect(app.home.hasUnreadNotifications, isFalse);
      expect(
        find.byKey(const ValueKey<String>('notifications-list')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('notification-real-checkin')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('notification-mock-comment-reply')),
        findsNothing,
      );
      expect(app.home.isNotificationRead('real-checkin'), isFalse);
      await tester.tap(
        find.byKey(const ValueKey<String>('notification-real-checkin')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(app.home.isNotificationRead('real-checkin'), isTrue);
      expect(app.home.tab, HomeTab.home);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byKey(const ValueKey<String>('nav-badge')), findsNothing);

      // The sheet opens closed with the horizontal avatar strip and no tabs.
      expect(find.byKey(const ValueKey<String>('sheet-people')), findsNothing);
      expect(find.byKey(const ValueKey<String>('sheet-places')), findsNothing);
      expect(find.byKey(const ValueKey<String>('add-member')), findsNothing);

      app.home.requestExpandSheet();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('sheet-people')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('sheet-places')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('people-row-owner')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey<String>('add-member')), findsNothing);
      await tester.tap(find.byKey(const ValueKey<String>('sheet-places')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey<String>('add-place')), findsNothing);

      app.dispose();
    },
  );
}
