import 'package:bruci/app/app_scope.dart';
import 'package:bruci/app/app_services.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/design/app_theme.dart';
import 'package:bruci/core/l10n/generated/app_localizations.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/data/models/connection_user.dart';
import 'package:bruci/features/connections/connections_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';

AppUser _user(String uid, String first, String last, String code) {
  final DateTime now = DateTime(2026, 1, 1);
  return AppUser(
    uid: uid,
    firstName: first,
    lastName: last,
    email: '$uid@example.com',
    userCode: code,
    createdAt: now,
    updatedAt: now,
  );
}

Future<({MemoryBackends mem, AppServices services})> _mount(
  WidgetTester tester, {
  Future<void> Function(MemoryBackends mem)? seed,
}) async {
  final MemoryBackends mem = MemoryBackends(
    session: const AuthSession(
      uid: 'me',
      provider: AuthProvider.google,
      email: 'me@example.com',
      displayName: 'Charles Santos',
    ),
  );
  final AppUser me = _user('me', 'Charles', 'Santos', 'AAAA1111');
  final AppUser alice = _user('alice', 'Alice', 'Silva', 'BBBB2222');
  final AppUser bob = _user('bob', 'Bob', 'Souza', 'CCCC3333');
  await mem.users.saveUser(me);
  await mem.users.saveUser(alice);
  await mem.users.saveUser(bob);
  await mem.circles.createCircle(name: 'Familia', owner: me);
  if (seed != null) await seed(mem);

  final AppServices services = AppServices(
    mem.toBackends(),
    alertTexts: () =>
        LocalizedAlertTexts(lookupAppLocalizations(const Locale('pt'))),
  );
  services.start();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));

  await tester.pumpWidget(
    AppScope(
      services: services,
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const ConnectionsScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  addTearDown(services.dispose);
  return (mem: mem, services: services);
}

void main() {
  testWidgets('shows empty states on Following and Followers tabs', (
    WidgetTester tester,
  ) async {
    await _mount(tester);

    expect(find.text('Você ainda não segue ninguém'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('connections-tab-followers')));
    await tester.pumpAndSettle();

    expect(find.text('Você ainda não tem seguidores'), findsOneWidget);
  });

  testWidgets('searches by code, sends follow request, and opens user sheet', (
    WidgetTester tester,
  ) async {
    await _mount(tester);

    await tester.enterText(
      find.byKey(const ValueKey<String>('connections-search')),
      '#BBBB2222',
    );
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text('Alice Silva'), findsOneWidget);
    expect(find.text('BBBB2222 - '), findsOneWidget);

    // Tap Follow in the list.
    await tester.tap(find.byKey(const ValueKey<String>('action-alice')));
    await tester.pumpAndSettle();

    // Clear search and verify Alice appears under Pending Requests.
    await tester.tap(find.byKey(const ValueKey<String>('connections-search-clear')));
    await tester.pumpAndSettle();

    expect(find.text('SOLICITAÇÕES PENDENTES'), findsOneWidget);
    expect(find.text('Alice Silva'), findsOneWidget);

    // Tap the row to open the user sheet.
    await tester.tap(find.text('Alice Silva'));
    await tester.pumpAndSettle();

    expect(find.text('#BBBB2222'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('sheet-primary-action')), findsOneWidget);
  });

  testWidgets('accepts incoming request on Followers tab', (
    WidgetTester tester,
  ) async {
    await _mount(
      tester,
      seed: (MemoryBackends mem) async {
        await mem.connections.update(
          'bob',
          const ConnectionUser(id: 'me', firstName: 'Charles', lastName: 'Santos'),
          ConnectionAction.follow,
        );
      },
    );

    await tester.tap(find.byKey(const ValueKey<String>('connections-tab-followers')));
    await tester.pumpAndSettle();

    expect(find.text('SOLICITAÇÕES PENDENTES'), findsOneWidget);
    expect(find.text('Bob Souza'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('accept-bob')));
    await tester.pumpAndSettle();

    expect(find.text('SOLICITAÇÕES PENDENTES'), findsNothing);
    expect(find.text('Bob Souza'), findsOneWidget);
  });

  testWidgets('opens My QR Code sheet with code, QR view, and share action', (
    WidgetTester tester,
  ) async {
    final ({MemoryBackends mem, AppServices services}) env = await _mount(
      tester,
    );

    await tester.tap(find.byKey(const ValueKey<String>('connections-my-qr')));
    await tester.pumpAndSettle();

    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('#AAAA1111'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('my-qr-share')));
    await tester.pumpAndSettle();

    expect(
      env.mem.actions.log,
      contains('share:Conecte-se comigo no Bruci usando o código #AAAA1111'),
    );
  });
}
