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
import 'package:bruci/data/models/member_location.dart';
import 'package:bruci/data/models/circle_member.dart';
import 'package:bruci/shared/widgets/edge_pin_layer.dart';
import 'package:bruci/shared/widgets/map_markers.dart';
import 'package:bruci/shared/widgets/auto_hide_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const GeoCoordinate _home = GeoCoordinate(-23.5505, -46.6333);

/// Opens the app with the owner in São Paulo and a second member at [guestAt],
/// then lets the camera settle.
Future<AppServices> _openWithGuestAt(
  WidgetTester tester,
  GeoCoordinate guestAt,
) async {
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
    final Circle circle = await app.circles.createCircle(
      'Family',
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    final AppUser guest = AppUser(
      uid: 'guest',
      firstName: 'Bia',
      lastName: 'Silva',
      email: 'bia@example.com',
      createdAt: now,
      updatedAt: now,
    );
    mem.circles.seedMember(
      CircleMember(
        uid: guest.uid,
        circleId: circle.id,
        firstName: guest.firstName,
        lastName: guest.lastName,
        joinedAt: now,
      ),
    );
    MemberLocation at(GeoCoordinate c) => MemberLocation(
      coordinate: c,
      accuracyMeters: 10,
      speedMps: 0,
      timestamp: DateTime.now(),
      since: DateTime.now(),
    );
    await mem.circles.publishLocation(circle.id, 'owner', at(_home));
    await mem.circles.publishLocation(circle.id, 'guest', at(guestAt));
    await Future<void>.delayed(const Duration(milliseconds: 40));
  });
  await tester.pumpWidget(BruciApp(services: app));
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 800));
  await tester.pump(const Duration(milliseconds: 800));
  expect(tester.takeException(), isNull);
  return app;
}

void main() {
  testWidgets('a member far outside the view gets a pin on the screen border', (
    WidgetTester tester,
  ) async {
    final AppServices app = await _openWithGuestAt(
      tester,
      const GeoCoordinate(35.68, 139.69),
    );
    expect(find.byType(EdgeMarker), findsOneWidget);

    // It sits on the real screen border (inside the screen). Nothing keeps it
    // clear of the buttons or the sheet: those just draw over it.
    final Rect pin = tester.getRect(find.byType(EdgeMarker));
    final Rect screen =
        Offset.zero & (tester.view.physicalSize / tester.view.devicePixelRatio);
    expect(
      pin.left >= screen.left &&
          pin.top >= screen.top &&
          pin.right <= screen.right &&
          pin.bottom <= screen.bottom,
      isTrue,
    );
    final bool onBorder =
        pin.left < 12 ||
        pin.top < 12 ||
        screen.width - pin.right < 12 ||
        screen.height - pin.bottom < 12;
    expect(onBorder, isTrue);

    // Drawn before (so under) the buttons and the sheet.
    final Finder stack = find
        .ancestor(of: find.byType(EdgePinOverlay), matching: find.byType(Stack))
        .first;
    final List<Widget> layers = tester.widget<Stack>(stack).children;
    int indexOf(bool Function(Widget) test) => layers.indexWhere(test);
    final int overlay = indexOf(
      (Widget w) => w is Positioned && w.child is EdgePinOverlay,
    );
    // O sheet agora vem dentro de um AutoHideOverlay (o último da pilha).
    final int sheet = layers.lastIndexWhere((Widget w) => w is AutoHideOverlay);
    expect(overlay, isNonNegative);
    expect(overlay, lessThan(sheet));
    app.dispose();
  });

  testWidgets('a member to the south reaches the bottom edge of the screen', (
    WidgetTester tester,
  ) async {
    final AppServices app = await _openWithGuestAt(
      tester,
      const GeoCoordinate(-60, -46.6333),
    );
    expect(find.byType(EdgeMarker), findsOneWidget);
    final Rect pin = tester.getRect(find.byType(EdgeMarker));
    // There is no bottom menu: the pin sits on the screen border itself.
    final Rect screen =
        Offset.zero & (tester.view.physicalSize / tester.view.devicePixelRatio);
    expect(screen.height - pin.bottom, lessThan(12));
    app.dispose();
  });

  testWidgets(
    'edge pins ignore status bar and navigation bar system padding',
    (WidgetTester tester) async {
      final double dpr = tester.view.devicePixelRatio;
      tester.view.padding = FakeViewPadding(
        top: 50 * dpr,
        bottom: 40 * dpr,
      );
      addTearDown(tester.view.resetPadding);

      final AppServices northApp = await _openWithGuestAt(
        tester,
        const GeoCoordinate(40, -46.6333),
      );
      expect(find.byType(EdgeMarker), findsOneWidget);
      final Rect northPin = tester.getRect(find.byType(EdgeMarker));
      expect(northPin.top, lessThan(12));
      northApp.dispose();

      final AppServices southApp = await _openWithGuestAt(
        tester,
        const GeoCoordinate(-60, -46.6333),
      );
      expect(find.byType(EdgeMarker), findsOneWidget);
      final Rect southPin = tester.getRect(find.byType(EdgeMarker));
      final Rect screen =
          Offset.zero & (tester.view.physicalSize / tester.view.devicePixelRatio);
      expect(screen.height - southPin.bottom, lessThan(12));
      southApp.dispose();
    },
  );
}
