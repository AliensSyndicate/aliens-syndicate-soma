import 'package:bruci/app/app_services.dart';
import 'package:bruci/app/bruci_app.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/design/tokens.dart';
import 'package:bruci/core/l10n/generated/app_localizations.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/data/models/app_settings.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/domain/map/overlay_visibility.dart';
import 'package:bruci/features/home/home_controller.dart';
import 'package:bruci/features/home/home_map_stage.dart';
import 'package:bruci/shared/widgets/app_avatar.dart';
import 'package:bruci/shared/widgets/app_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'AppNavigation renders 5 buttons with transparent unselected bg and darker selected bg',
    (WidgetTester tester) async {
      int selectedIndex = 1;
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) => Scaffold(
              bottomNavigationBar: AppNavigation(
                currentIndex: selectedIndex,
                onTap: (int i) => setState(() => selectedIndex = i),
                items: <AppNavigationItem>[
                  const AppNavigationItem(
                    key: ValueKey<String>('nav-0'),
                    icon: AppIcons.tabHome,
                    semanticLabel: 'Home',
                  ),
                  const AppNavigationItem(
                    key: ValueKey<String>('nav-1'),
                    icon: AppIcons.tabConnections,
                    semanticLabel: 'Connections',
                  ),
                  const AppNavigationItem(
                    key: ValueKey<String>('nav-2'),
                    icon: AppIcons.tabGroups,
                    semanticLabel: 'Groups',
                  ),
                  AppNavigationItem(
                    key: const ValueKey<String>('nav-3'),
                    semanticLabel: 'Profile',
                    builder: (_) => const AppAvatar(seed: 'u1', initials: 'AS'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      Color? buttonBg(String key) {
        final AnimatedContainer container = tester.widget<AnimatedContainer>(
          find.descendant(
            of: find.byKey(ValueKey<String>(key)),
            matching: find.byType(AnimatedContainer),
          ),
        );
        return (container.decoration as ShapeDecoration?)?.color;
      }

      expect(buttonBg('nav-0'), Colors.transparent);
      expect(buttonBg('nav-1'), Glass.navSelected);
      expect(buttonBg('nav-2'), Colors.transparent);
      expect(buttonBg('nav-3'), Colors.transparent);

      await tester.tap(find.byKey(const ValueKey<String>('nav-3')));
      await tester.pumpAndSettle();

      expect(selectedIndex, 3);
      expect(buttonBg('nav-1'), Colors.transparent);
      expect(buttonBg('nav-3'), Glass.navSelected);
    },
  );

  testWidgets(
    'HomeShell switches across Home, Connections, Groups and Profile',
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

      await tester.pumpWidget(BruciApp(services: app));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(AppNavigation), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('nav-home')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('nav-feed')), findsNothing);
      expect(find.byKey(const ValueKey<String>('nav-groups')), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('nav-connections')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('nav-notifications')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey<String>('nav-profile')), findsOneWidget);
      // Notificações é o 4º item, entre Grupos e Perfil.
      final List<double> navX =
          <String>[
                'nav-home',
                'nav-connections',
                'nav-groups',
                'nav-notifications',
                'nav-profile',
              ]
              .map(
                (String k) =>
                    tester.getCenter(find.byKey(ValueKey<String>(k))).dx,
              )
              .toList();
      expect(navX, orderedEquals(<double>[...navX]..sort()));
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('nav-profile')),
          matching: find.byType(AppAvatar),
        ),
        findsOneWidget,
      );
      expect(app.home.tab, HomeTab.home);

      // O menu some junto com os overlays quando o usuário mexe no mapa.
      double navOpacity() => tester
          .widget<AnimatedOpacity>(
            find
                .ancestor(
                  of: find.byType(AppNavigation),
                  matching: find.byType(AnimatedOpacity),
                )
                .first,
          )
          .opacity;
      final OverlayVisibility overlays = tester
          .widget<HomeMapStage>(find.byType(HomeMapStage))
          .overlays;
      expect(navOpacity(), 1);
      overlays.gesture();
      await tester.pump();
      expect(navOpacity(), 0);
      await tester.pump(const Duration(milliseconds: 1100));
      expect(navOpacity(), 1);
      overlays.gesture();
      await tester.pump();
      app.home.selectTab(HomeTab.connections);
      await tester.pump();
      expect(navOpacity(), 1); // fora da Home o menu nunca some
      app.home.selectTab(HomeTab.home);
      await tester.pump(const Duration(milliseconds: 1100));

      await tester.tap(find.byKey(const ValueKey<String>('nav-connections')));
      await tester.pumpAndSettle();
      expect(app.home.tab, HomeTab.connections);

      await tester.tap(find.byKey(const ValueKey<String>('nav-groups')));
      await tester.pumpAndSettle();
      expect(app.home.tab, HomeTab.groups);

      await tester.tap(find.byKey(const ValueKey<String>('nav-profile')));
      await tester.pumpAndSettle();
      expect(app.home.tab, HomeTab.profile);

      await tester.tap(find.byKey(const ValueKey<String>('nav-home')));
      await tester.pumpAndSettle();
      expect(app.home.tab, HomeTab.home);

      app.dispose();
    },
  );
}
