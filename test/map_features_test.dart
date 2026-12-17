import 'package:bruci/app/app_services.dart';
import 'package:bruci/app/bruci_app.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/l10n/generated/app_localizations.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/core/utils/geo.dart';
import 'package:bruci/data/models/app_settings.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/data/models/circle.dart';
import 'package:bruci/data/models/circle_member.dart';
import 'package:bruci/data/models/member_location.dart';
import 'package:bruci/features/map/widgets/temporary_pin_sheet.dart';
import 'package:bruci/shared/widgets/auto_hide_overlay.dart';
import 'package:bruci/shared/widgets/map_markers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const GeoCoordinate _home = GeoCoordinate(-23.5505, -46.6333);

/// Abre o app com a dona em São Paulo e uma convidada ao lado.
Future<AppServices> _open(
  WidgetTester tester, {
  bool guestSharing = true,
  Duration guestAge = Duration.zero,
}) async {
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
    final Circle circle = await app.circles.createCircle('Family');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    mem.circles.seedMember(
      CircleMember(
        uid: 'guest',
        circleId: circle.id,
        firstName: 'Bia',
        lastName: 'Silva',
        sharingLocation: guestSharing,
        joinedAt: now,
      ),
    );
    MemberLocation at(GeoCoordinate c, DateTime t) => MemberLocation(
      coordinate: c,
      accuracyMeters: 10,
      speedMps: 0,
      timestamp: t,
      since: t,
    );
    await mem.circles.publishLocation(circle.id, 'owner', at(_home, now));
    await mem.circles.publishLocation(
      circle.id,
      'guest',
      at(const GeoCoordinate(-23.5505, -46.6274), now.subtract(guestAge)),
    );
    await Future<void>.delayed(const Duration(milliseconds: 40));
  });
  await tester.pumpWidget(BruciApp(services: app));
  for (int i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 800));
  }
  return app;
}

void main() {
  testWidgets('a recent shared location is a white pin without a time label', (
    WidgetTester tester,
  ) async {
    final AppServices app = await _open(tester);
    expect(find.byType(MemberMarker), findsNWidgets(2));
    expect(find.byKey(const ValueKey<String>('stale-pin-label')), findsNothing);
    app.dispose();
  });

  testWidgets('active sharing with an old fix is a red pin showing the last update time', (
    WidgetTester tester,
  ) async {
    final AppServices app = await _open(
      tester,
      guestAge: const Duration(hours: 3),
    );
    expect(
      find.byKey(const ValueKey<String>('stale-pin-label')),
      findsOneWidget,
    );
    app.dispose();
  });

  testWidgets('a person who does not share has no pin at all', (
    WidgetTester tester,
  ) async {
    final AppServices app = await _open(tester, guestSharing: false);
    // Só a própria pessoa aparece; ausência de consentimento não vira pin vermelho.
    expect(find.byType(MemberMarker), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('stale-pin-label')), findsNothing);
    app.dispose();
  });

  testWidgets('long press drops a temporary pin with a sheet; closing it removes the pin', (
    WidgetTester tester,
  ) async {
    final AppServices app = await _open(tester);
    expect(find.byKey(const ValueKey<String>('temporary-pin')), findsNothing);

    await tester.longPressAt(const Offset(400, 260));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(TemporaryPinSheet), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('temporary-pin')), findsOneWidget);
    // Sem serviço de geocodificação, cai nas coordenadas.
    expect(
      find.byKey(const ValueKey<String>('temporary-pin-coordinates')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey<String>('temporary-pin-save')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('temporary-pin-route')), findsOneWidget);

    // Fecha o sheet tocando na área escura acima dele.
    await tester.tapAt(const Offset(400, 20));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(TemporaryPinSheet), findsNothing);
    expect(find.byKey(const ValueKey<String>('temporary-pin')), findsNothing);
    app.dispose();
  });

  testWidgets('dragging the map fades overlays out and they come back after the pause', (
    WidgetTester tester,
  ) async {
    final AppServices app = await _open(tester);
    double opacity() => tester
        .widgetList<AnimatedOpacity>(
          find.descendant(
            of: find.byType(AutoHideOverlay),
            matching: find.byType(AnimatedOpacity),
          ),
        )
        .first
        .opacity;
    expect(opacity(), 1);

    final TestGesture g = await tester.startGesture(const Offset(400, 260));
    await g.moveBy(const Offset(40, 0));
    await tester.pump(const Duration(milliseconds: 50));
    await g.moveBy(const Offset(40, 0));
    await tester.pump(const Duration(milliseconds: 250));
    expect(opacity(), 0);

    await g.up();
    // Ainda oculto logo depois de soltar; volta depois de ~1 s.
    await tester.pump(const Duration(milliseconds: 500));
    expect(opacity(), 0);
    await tester.pump(const Duration(milliseconds: 1500));
    expect(opacity(), 1);
    app.dispose();
  });
}
