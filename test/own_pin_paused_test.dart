import 'package:bruci/app/app_services.dart';
import 'package:bruci/app/bruci_app.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/l10n/generated/app_localizations.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/core/utils/geo.dart';
import 'package:bruci/data/models/app_settings.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/data/models/member_location.dart';
import 'package:bruci/data/models/member_role.dart';
import 'package:bruci/shared/widgets/map_markers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// While the person pauses sharing, their own pin stays on the map (last known
/// place, kept on this phone) with the red frame; resuming turns it green.
void main() {
  testWidgets('own pin turns red while sharing is paused and green again after', (WidgetTester tester) async {
    const MethodChannel paths = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      paths,
      (MethodCall call) async => '/tmp',
    );
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(paths, null));

    final DateTime now = DateTime.now();
    final MemoryBackends mem = MemoryBackends(
      session: const AuthSession(uid: 'owner', provider: AuthProvider.google),
      settings: const AppSettings(permissionsPrimerSeen: true),
    );
    final AppServices app = (await tester.runAsync(() async {
      await mem.users.saveUser(AppUser(
        uid: 'owner',
        firstName: 'Ana',
        lastName: 'Silva',
        email: 'ana@example.com',
        createdAt: now,
        updatedAt: now,
      ));
      final AppServices services = AppServices(
        mem.toBackends(),
        alertTexts: () => LocalizedAlertTexts(lookupAppLocalizations(const Locale('pt'))),
      )..start();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final circle = await services.circles.createCircle('Família', MemberRole.mom);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await mem.circles.publishLocation(
        circle.id,
        'owner',
        MemberLocation(
          coordinate: const GeoCoordinate(-23.5505, -46.6333),
          accuracyMeters: 10,
          speedMps: 0,
          timestamp: DateTime.now(),
          since: DateTime.now(),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      return services;
    }))!;

    await tester.pumpWidget(BruciApp(services: app));
    for (int i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }

    bool ownSharing() => tester
        .widgetList<MemberMarker>(find.byType(MemberMarker))
        .where((MemberMarker m) => m.seed == 'owner')
        .map((MemberMarker m) => m.sharing)
        .single;

    expect(ownSharing(), isTrue);

    final String circleId = app.circles.activeCircle!.id;
    await tester.runAsync(() => app.circles.setLocationSharing(circleId, enabled: false));
    for (int i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(app.circles.lastOwnLocationIn(circleId), isNotNull);
    expect(ownSharing(), isFalse);

    await tester.runAsync(() => app.circles.setLocationSharing(circleId, enabled: true));
    for (int i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(ownSharing(), isTrue, reason: 'resuming keeps the last place, now green');
    expect(tester.takeException(), isNull);
    app.dispose();
  });
}
