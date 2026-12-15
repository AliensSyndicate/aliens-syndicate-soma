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
import 'package:bruci/data/models/circle_event.dart';
import 'package:bruci/data/models/circle_member.dart';
import 'package:bruci/data/models/member_location.dart';
import 'package:bruci/features/feed/feed_screen.dart';
import 'package:bruci/features/home/home_controller.dart';
import 'package:bruci/features/map/location_tab.dart';
import 'package:bruci/shared/widgets/app_map.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart' show LatLng;

Future<AppServices> _seedApp(WidgetTester tester) async {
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
    await mem.circles.publishLocation(
      circle.id,
      'owner',
      MemberLocation(
        coordinate: const GeoCoordinate(-23.5505, -46.6333),
        accuracyMeters: 8,
        speedMps: 0,
        timestamp: now,
        since: now,
      ),
    );
    await mem.events.addEvent(
      CircleEvent(
        id: 'evt-checkin-1',
        circleId: circle.id,
        type: CircleEventType.checkIn,
        actorUid: 'owner',
        actorName: 'Ana Silva',
        placeName: 'Parque Ibirapuera',
        coordinate: const GeoCoordinate(-23.5874, -46.6576),
        createdAt: now.subtract(const Duration(minutes: 5)),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 30));
  });

  return app;
}

void main() {
  testWidgets(
    'Home and Feed share one persistent AppMap, cross-fade overlays, and glide camera to each tab pin',
    (WidgetTester tester) async {
      final AppServices app = await _seedApp(tester);
      addTearDown(app.dispose);

      await tester.pumpWidget(BruciApp(services: app));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(AppMap, skipOffstage: false), findsOneWidget);
      expect(find.byType(FlutterMap, skipOffstage: false), findsOneWidget);

      final Element mapElementBefore = tester.element(
        find.byType(FlutterMap, skipOffstage: false),
      );
      final MapController mapController = tester
          .widget<AppMap>(find.byType(AppMap))
          .controller;
      final LatLng homeCenter = mapController.camera.center;

      expect(find.byType(LocationTab), findsOneWidget);
      expect(find.byType(FeedScreen), findsNothing);

      await tester.tap(find.byKey(const ValueKey<String>('nav-feed')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 225));

      expect(
        tester.element(find.byType(FlutterMap, skipOffstage: false)),
        same(mapElementBefore),
      );

      final Iterable<Opacity> opacitiesMidForward = tester.widgetList<Opacity>(
        find.ancestor(
          of: find.byType(LocationTab, skipOffstage: false),
          matching: find.byType(Opacity, skipOffstage: false),
        ),
      );
      expect(
        opacitiesMidForward.any((Opacity o) => o.opacity > 0 && o.opacity < 1),
        isTrue,
      );

      await tester.pumpAndSettle();

      expect(app.home.tab, HomeTab.feed);
      expect(find.byType(FeedScreen), findsOneWidget);
      expect(find.byType(LocationTab), findsNothing);
      expect(
        tester.element(find.byType(FlutterMap, skipOffstage: false)),
        same(mapElementBefore),
      );

      final LatLng feedCenter = mapController.camera.center;
      expect(
        (feedCenter.latitude - homeCenter.latitude).abs() +
            (feedCenter.longitude - homeCenter.longitude).abs(),
        greaterThan(0.01),
      );

      await tester.tap(find.byKey(const ValueKey<String>('nav-home')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 225));

      expect(
        tester.element(find.byType(FlutterMap, skipOffstage: false)),
        same(mapElementBefore),
      );

      await tester.pumpAndSettle();

      expect(app.home.tab, HomeTab.home);
      expect(find.byType(LocationTab), findsOneWidget);
      expect(find.byType(FeedScreen), findsNothing);
      expect(
        tester.element(find.byType(FlutterMap, skipOffstage: false)),
        same(mapElementBefore),
      );

      final LatLng returnedHomeCenter = mapController.camera.center;
      expect(
        (returnedHomeCenter.latitude - homeCenter.latitude).abs(),
        lessThan(0.002),
      );
      expect(
        (returnedHomeCenter.longitude - homeCenter.longitude).abs(),
        lessThan(0.002),
      );
    },
  );

  testWidgets(
    'Switching from Groups to Feed reuses the same AppMap without Home ghosting',
    (WidgetTester tester) async {
      final AppServices app = await _seedApp(tester);
      addTearDown(app.dispose);

      await tester.pumpWidget(BruciApp(services: app));
      await tester.pump(const Duration(milliseconds: 400));

      final Element mapElement = tester.element(
        find.byType(FlutterMap, skipOffstage: false),
      );

      await tester.tap(find.byKey(const ValueKey<String>('nav-groups')));
      await tester.pumpAndSettle();
      expect(app.home.tab, HomeTab.groups);

      await tester.tap(find.byKey(const ValueKey<String>('nav-feed')));
      await tester.pump();

      expect(find.byType(FeedScreen), findsOneWidget);
      expect(find.byType(LocationTab), findsNothing);
      expect(
        tester.element(find.byType(FlutterMap, skipOffstage: false)),
        same(mapElement),
      );
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'Starting the app on Home keeps the user pin centered in the visible map even with other members nearby',
    (WidgetTester tester) async {
      final MemoryBackends mem = MemoryBackends(
        session: const AuthSession(uid: 'owner', provider: AuthProvider.google),
        settings: const AppSettings(permissionsPrimerSeen: true),
      );
      final DateTime now = DateTime.now();
      final AppUser ownerUser = AppUser(
        uid: 'owner',
        firstName: 'Ana',
        lastName: 'Silva',
        email: 'ana@example.com',
        createdAt: now,
        updatedAt: now,
      );
      await mem.users.saveUser(ownerUser);
      final AppServices app = AppServices(
        mem.toBackends(),
        alertTexts: () =>
            LocalizedAlertTexts(lookupAppLocalizations(const Locale('en'))),
      )..start();
      addTearDown(app.dispose);

      const GeoCoordinate ownerCoord = GeoCoordinate(-23.5505, -46.6333);
      const GeoCoordinate friendCoord = GeoCoordinate(-23.6200, -46.7000);

      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        final Circle circle = await app.circles.createCircle('Family');
        mem.circles.seedMember(
          CircleMember(
            uid: 'friend',
            circleId: circle.id,
            firstName: 'Bruno',
            lastName: 'Costa',
            joinedAt: now,
          ),
        );
        await mem.circles.publishLocation(
          circle.id,
          'owner',
          MemberLocation(
            coordinate: ownerCoord,
            accuracyMeters: 8,
            speedMps: 0,
            timestamp: now,
            since: now,
          ),
        );
        await mem.circles.publishLocation(
          circle.id,
          'friend',
          MemberLocation(
            coordinate: friendCoord,
            accuracyMeters: 8,
            speedMps: 0,
            timestamp: now,
            since: now,
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 30));
      });

      await tester.pumpWidget(BruciApp(services: app));
      await tester.pumpAndSettle();

      final MapController mapController = tester
          .widget<AppMap>(find.byType(AppMap))
          .controller;
      final Offset pinScreen = mapController.camera.latLngToScreenOffset(
        LatLng(ownerCoord.latitude, ownerCoord.longitude),
      );
      final Size screenSize = tester.getSize(find.byType(AppMap));

      // O pin do usuário deve permanecer centralizado horizontalmente no mapa.
      expect((pinScreen.dx - screenSize.width / 2).abs(), lessThan(2.0));
      // E no meio vertical da área visível (acima do sheet e abaixo do topo).
      expect(pinScreen.dy, greaterThan(screenSize.height * 0.25));
      expect(pinScreen.dy, lessThan(screenSize.height * 0.6));
      expect(
        (mapController.camera.center.longitude - ownerCoord.longitude).abs(),
        lessThan(0.001),
      );
    },
  );
}
