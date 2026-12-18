import 'package:bruci/app/app_services.dart';
import 'package:bruci/app/bruci_app.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/l10n/generated/app_localizations.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/data/models/app_settings.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/features/home/home_controller.dart';
import 'package:bruci/shared/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('skeleton widgets', () {
    testWidgets('list fits short areas without overflow and keeps pulsing', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox(height: 200, child: SkeletonList(count: 7)),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const ValueKey<String>('skeleton-row-0')),
        findsOneWidget,
      );
      expect(tester.hasRunningAnimations, isTrue);
    });

    testWidgets('stands still when animations are disabled', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MaterialApp(home: Scaffold(body: SkeletonList(count: 3))),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('skeleton-row-2')),
        findsOneWidget,
      );
    });

    testWidgets('grid renders its cells', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: SkeletonGrid(count: 4))),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const ValueKey<String>('skeleton-cell-0')),
        findsOneWidget,
      );
    });
  });

  group('tabs show a skeleton until their data arrives', () {
    Future<AppServices> signedIn(WidgetTester tester) async {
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
      final AppServices app = AppServices(
        mem.toBackends(),
        alertTexts: () =>
            LocalizedAlertTexts(lookupAppLocalizations(const Locale('en'))),
      )..start();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await app.groups.createGroup('Family');
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      return app;
    }

    testWidgets('groups and notifications swap the skeleton for content', (
      WidgetTester tester,
    ) async {
      // O cache de tiles do mapa pede um diretório ao plugin path_provider.
      const MethodChannel paths = MethodChannel(
        'plugins.flutter.io/path_provider',
      );
      final TestDefaultBinaryMessenger messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        paths,
        (MethodCall call) async => '/tmp',
      );
      addTearDown(() => messenger.setMockMethodCallHandler(paths, null));
      final AppServices app = await signedIn(tester);
      await tester.pumpWidget(BruciApp(services: app));
      await tester.pump(const Duration(milliseconds: 500));

      app.home.selectTab(HomeTab.connections);
      await tester.pump();
      // A lista ainda está sendo buscada: esqueleto no lugar do spinner.
      expect(find.byType(SkeletonList), findsOneWidget);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(SkeletonList), findsNothing);

      app.home.selectTab(HomeTab.groups);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(SkeletonGrid), findsNothing);
      expect(find.text('Family'), findsWidgets);

      app.home.selectTab(HomeTab.notifications);
      await tester.pump();
      // O grupo ativo ainda não respondeu com eventos: esqueleto.
      expect(find.byType(SkeletonList), findsOneWidget);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(SkeletonList), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('nav-notifications')),
        findsOneWidget,
      );
      app.dispose();
    });
  });
}
