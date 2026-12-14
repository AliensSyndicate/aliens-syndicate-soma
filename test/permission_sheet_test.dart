import 'package:bruci/app/app_scope.dart';
import 'package:bruci/app/app_services.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/l10n/generated/app_localizations.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/data/models/app_settings.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/data/models/member_role.dart';
import 'package:bruci/features/session/session_controller.dart';
import 'package:bruci/services/permissions/permission_service.dart';
import 'package:bruci/shared/widgets/permission_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

AppServices _buildServices(MemoryBackends mem) => AppServices(
  mem.toBackends(),
  alertTexts: () =>
      LocalizedAlertTexts(lookupAppLocalizations(const Locale('pt'))),
)..start();

Widget _wrap(AppServices services, Widget child) => AppScope(
  services: services,
  child: MaterialApp(
    locale: const Locale('pt'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: Scaffold(body: child),
  ),
);

void main() {
  test('onboarding reaches ready without requesting any permissions', () async {
    final MemoryBackends mem = MemoryBackends(
      session: const AuthSession(uid: 'u1', provider: AuthProvider.google),
      settings: const AppSettings(permissionsPrimerSeen: false),
    );
    mem.permissions.setStatus(AppPermission.location, AppPermissionStatus.denied);
    mem.permissions.setStatus(
      AppPermission.notifications,
      AppPermissionStatus.denied,
    );
    final DateTime now = DateTime.now();
    final AppUser user = AppUser(
      uid: 'u1',
      firstName: 'Ana',
      lastName: 'Lima',
      email: 'ana@example.com',
      createdAt: now,
      updatedAt: now,
    );
    await mem.users.saveUser(user);
    await mem.circles.createCircle(
      owner: user,
      name: 'Casa',
      role: MemberRole.other,
    );

    final AppServices app = _buildServices(mem);
    addTearDown(app.dispose);
    await Future<void>.delayed(Duration.zero);

    expect(app.session.stage, SessionStage.ready);
    expect(mem.permissions.requested, isEmpty);
  });

  testWidgets('returns true without showing sheet when already granted', (
    WidgetTester tester,
  ) async {
    final MemoryBackends mem = MemoryBackends();
    mem.permissions.setStatus(AppPermission.camera, AppPermissionStatus.granted);
    final AppServices app = _buildServices(mem);
    addTearDown(app.dispose);

    bool? result;
    await tester.pumpWidget(
      _wrap(
        app,
        Builder(
          builder: (BuildContext context) => ElevatedButton(
            onPressed: () async {
              result = await ensureAppPermission(context, AppPermission.camera);
            },
            child: const Text('Go'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Go'));
    await tester.pumpAndSettle();

    expect(result, isTrue);
    expect(mem.permissions.requested, isEmpty);
    expect(find.byKey(const ValueKey<String>('permission-primary-camera')), findsNothing);
  });

  testWidgets('shows modal sheet on first use and requests OS permission on tap', (
    WidgetTester tester,
  ) async {
    final MemoryBackends mem = MemoryBackends();
    mem.permissions.setStatus(AppPermission.camera, AppPermissionStatus.denied);
    final AppServices app = _buildServices(mem);
    addTearDown(app.dispose);

    bool? result;
    await tester.pumpWidget(
      _wrap(
        app,
        Builder(
          builder: (BuildContext context) => ElevatedButton(
            onPressed: () async {
              result = await ensureAppPermission(context, AppPermission.camera);
            },
            child: const Text('Open Camera'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Camera'));
    await tester.pumpAndSettle();

    final Finder allowButton = find.byKey(
      const ValueKey<String>('permission-primary-camera'),
    );
    expect(allowButton, findsOneWidget);
    expect(mem.permissions.requested, isEmpty);

    await tester.tap(allowButton);
    await tester.pumpAndSettle();

    expect(mem.permissions.requested, <AppPermission>[AppPermission.camera]);
    expect(result, isTrue);
  });

  testWidgets('offers open settings when permanently denied', (
    WidgetTester tester,
  ) async {
    final MemoryBackends mem = MemoryBackends();
    mem.permissions.setStatus(
      AppPermission.notifications,
      AppPermissionStatus.permanentlyDenied,
    );
    final AppServices app = _buildServices(mem);
    addTearDown(app.dispose);

    await tester.pumpWidget(
      _wrap(
        app,
        Builder(
          builder: (BuildContext context) => ElevatedButton(
            onPressed: () async {
              await ensureAppPermission(context, AppPermission.notifications);
            },
            child: const Text('Enable Alerts'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Enable Alerts'));
    await tester.pumpAndSettle();

    expect(find.text('Abrir ajustes'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey<String>('permission-primary-notifications')),
    );
    await tester.pumpAndSettle();

    expect(mem.permissions.openSettingsCalls, 1);
    expect(mem.permissions.requested, isEmpty);
  });

  testWidgets('dismisses sheet without requesting when user taps not now', (
    WidgetTester tester,
  ) async {
    final MemoryBackends mem = MemoryBackends();
    mem.permissions.setStatus(
      AppPermission.location,
      AppPermissionStatus.denied,
    );
    final AppServices app = _buildServices(mem);
    addTearDown(app.dispose);

    bool? result;
    await tester.pumpWidget(
      _wrap(
        app,
        Builder(
          builder: (BuildContext context) => ElevatedButton(
            onPressed: () async {
              result = await ensureAppPermission(
                context,
                AppPermission.location,
              );
            },
            child: const Text('Share'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey<String>('permission-dismiss-location')),
    );
    await tester.pumpAndSettle();

    expect(result, isFalse);
    expect(mem.permissions.requested, isEmpty);
  });
}
