import 'dart:io';
import 'dart:typed_data';

import 'package:bruci/app/app_scope.dart';
import 'package:bruci/app/app_services.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/design/app_theme.dart';
import 'package:bruci/core/design/tokens.dart';
import 'package:bruci/core/l10n/generated/app_localizations.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/core/utils/geo.dart';
import 'package:bruci/data/models/app_settings.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/data/models/circle.dart';
import 'package:bruci/data/models/circle_event.dart';
import 'package:bruci/data/models/nearby_place.dart';
import 'package:bruci/data/models/place.dart';
import 'package:bruci/data/models/rastro.dart';
import 'package:bruci/domain/geofence/geofence_engine.dart';
import 'package:bruci/features/feed/check_in_controller.dart';
import 'package:bruci/features/feed/feed_screen.dart';
import 'package:bruci/features/map/location_tab.dart';
import 'package:bruci/features/rastro/rastro_record_screen.dart';
import 'package:bruci/features/rastro/rastro_reels_screen.dart';
import 'package:bruci/services/location/location_source.dart';
import 'package:bruci/services/rastro/rastro_video_compressor.dart';
import 'package:bruci/shared/widgets/floating_map_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<(MemoryBackends, AppServices, Circle)> _buildSignedInServices() async {
  const AuthSession session = AuthSession(
    uid: 'u1',
    provider: AuthProvider.google,
    displayName: 'Ana Silva',
  );
  final MemoryBackends mem = MemoryBackends(
    session: session,
    settings: const AppSettings(permissionsPrimerSeen: true),
  );
  mem.location.emit(
    LocationFix(
      coordinate: const GeoCoordinate(-23.5614, -46.6559),
      accuracyMeters: 10,
      speedMps: 0,
      headingDegrees: 0,
      timestamp: DateTime(2026, 6, 1, 12),
    ),
  );
  final AppUser user = AppUser(
    uid: 'u1',
    firstName: 'Ana',
    lastName: 'Silva',
    email: 'ana@example.com',
    createdAt: DateTime(2026, 6, 1),
    updatedAt: DateTime(2026, 6, 1),
  );
  await mem.users.saveUser(user);
  final Circle circle = await mem.circles.createCircle(
    name: 'Família',
    owner: user,
  );
  await mem.users.saveUser(user.copyWith(activeCircleId: circle.id));

  final AppServices services = AppServices(
    mem.toBackends(),
    alertTexts: () => LocalizedAlertTexts(
      lookupAppLocalizations(const Locale('pt')),
    ),
  )..start();
  return (mem, services, circle);
}

Widget _wrapApp(AppServices services, Widget child) => AppScope(
  services: services,
  child: MaterialApp(
    theme: AppTheme.light(),
    locale: const Locale('pt'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  ),
);

void main() {
  testWidgets(
    'Home removes Check-in, puts Groups on the left, and Layers + Recenter horizontally on the right',
    (WidgetTester tester) async {
      final (MemoryBackends _, AppServices services, Circle _) =
          await _buildSignedInServices();
      addTearDown(services.dispose);

      await tester.pumpWidget(_wrapApp(services, const LocationTab()));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byKey(const ValueKey<String>('check-in')), findsNothing);

      final Finder switcher = find.byKey(
        const ValueKey<String>('circle-switcher'),
      );
      final Finder layers = find.byKey(const ValueKey<String>('map-style'));
      final Finder recenter = find.byKey(const ValueKey<String>('recenter'));

      expect(switcher, findsOneWidget);
      expect(layers, findsOneWidget);
      expect(recenter, findsOneWidget);

      final Rect switcherRect = tester.getRect(switcher);
      final Rect layersRect = tester.getRect(layers);
      final Rect recenterRect = tester.getRect(recenter);

      // Grupos à esquerda; Camadas e Localização à direita na mesma linha horizontal.
      expect(switcherRect.left, lessThan(layersRect.left));
      expect(layersRect.left, lessThan(recenterRect.left));
      expect((switcherRect.center.dy - layersRect.center.dy).abs(), lessThan(2));
      expect((layersRect.center.dy - recenterRect.center.dy).abs(), lessThan(2));
    },
  );

  testWidgets(
    'Feed shows centered primary-green Check-in button and opens Check-in modal',
    (WidgetTester tester) async {
      final (MemoryBackends mem, AppServices services, Circle _) =
          await _buildSignedInServices();
      addTearDown(services.dispose);
      mem.nearbyPlaces.nearby = const <NearbyPlace>[
        NearbyPlace(
          id: 'p-cafe',
          name: 'Café Paulista',
          category: 'cafe',
          coordinate: GeoCoordinate(-23.5615, -46.6560),
          distanceMeters: 25,
          address: 'Av. Paulista, 1000',
        ),
      ];

      await tester.pumpWidget(_wrapApp(services, const FeedScreen()));
      await tester.pump(const Duration(milliseconds: 200));

      final Finder checkInFinder = find.byKey(
        const ValueKey<String>('check-in'),
      );
      expect(checkInFinder, findsOneWidget);

      final FloatingMapButton btn = tester.widget<FloatingMapButton>(
        checkInFinder,
      );
      expect(btn.background, BackgroundColors.brand);
      expect(btn.foreground, TextColors.onBrand);

      final double screenCenterX =
          tester.getSize(find.byType(FeedScreen)).width / 2;
      final double btnCenterX = tester.getCenter(checkInFinder).dx;
      expect((btnCenterX - screenCenterX).abs(), lessThan(2));

      await tester.tap(checkInFinder);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byKey(const ValueKey<String>('check-in-sheet')), findsOneWidget);
      expect(find.text('Café Paulista'), findsAtLeastNWidgets(1));

      // Publica apenas com a localização (texto e mídia opcionais).
      await tester.tap(
        find.byKey(const ValueKey<String>('checkin-publish-button')),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byKey(const ValueKey<String>('check-in-sheet')), findsNothing);
      final List<CircleEvent> published = mem.events.events.values
          .where((CircleEvent e) => e.type == CircleEventType.checkIn)
          .toList();
      expect(published, hasLength(1));
      expect(published.single.placeName, 'Café Paulista');

      // Verifica notificação local de progresso -> atualização no mesmo ID para publicado.
      expect(mem.notifications.entries, hasLength(2));
      expect(mem.notifications.entries[0].title, 'Publicando check-in');
      expect(mem.notifications.entries[0].ongoing, isTrue);
      expect(mem.notifications.entries[1].title, 'Check-in publicado');
      expect(mem.notifications.entries[1].ongoing, isFalse);
      expect(
        mem.notifications.entries[0].id,
        equals(mem.notifications.entries[1].id),
      );
    },
  );

  testWidgets(
    'Publishing a Rastro pops back to Feed immediately and updates the same push notification from generating to published',
    (WidgetTester tester) async {
      final (MemoryBackends mem, AppServices services, Circle _) =
          await _buildSignedInServices();
      addTearDown(services.dispose);

      final File tempVideo = File(
        '${Directory.systemTemp.path}/rastro_bg_test_${DateTime.now().microsecondsSinceEpoch}.mp4',
      );
      await tester.runAsync(() => tempVideo.writeAsBytes(<int>[1, 2, 3, 4, 5]));
      addTearDown(() {
        if (tempVideo.existsSync()) tempVideo.deleteSync();
      });

      await tester.pumpWidget(
        AppScope(
          services: services,
          child: MaterialApp(
            theme: AppTheme.light(),
            locale: const Locale('pt'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (BuildContext context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    key: const ValueKey<String>('open-rastro'),
                    onPressed: () => Navigator.of(context).push<bool>(
                      MaterialPageRoute<bool>(
                        builder: (_) => RastroRecordScreen(
                          placeName: 'Parque Ibirapuera',
                          initialPreviewForTest: CompressedRastroVideo(
                            outputPath: tempVideo.path,
                            durationMs: 3000,
                            width: 720,
                            height: 1280,
                            fps: 15,
                            bitrateBps: 900000,
                            sizeBytes: 5,
                            processingMs: 100,
                          ),
                        ),
                      ),
                    ),
                    child: const Text('Feed'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.byKey(const ValueKey<String>('open-rastro')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.byKey(const ValueKey<String>('rastro-publish-button')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('rastro-publish-button')),
      );
      await tester.pumpAndSettle();

      // Voltou imediatamente para a tela anterior (Feed).
      expect(find.byKey(const ValueKey<String>('open-rastro')), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('rastro-record-screen')),
        findsNothing,
      );

      // Aguarda a tarefa em segundo plano concluir a leitura do arquivo e publicação.
      for (int i = 0; i < 20 && mem.notifications.entries.length < 2; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }

      // Notificação local mudou no mesmo ID de gerando -> publicado.
      expect(mem.notifications.entries, hasLength(2));
      expect(mem.notifications.entries[0].title, 'Publicando rastro');
      expect(mem.notifications.entries[0].ongoing, isTrue);
      expect(mem.notifications.entries[1].title, 'Rastro publicado');
      expect(mem.notifications.entries[1].ongoing, isFalse);
      expect(
        mem.notifications.entries[0].id,
        equals(mem.notifications.entries[1].id),
      );
    },
  );

  test(
    'CheckInController custom name preserves real geographic coordinates and prevents duplicates',
    () async {
      final (MemoryBackends mem, AppServices services, Circle _) =
          await _buildSignedInServices();
      addTearDown(services.dispose);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      const GeoCoordinate realCoord = GeoCoordinate(-23.5614, -46.6559);
      mem.location.emit(
        LocationFix(
          coordinate: realCoord,
          accuracyMeters: 8,
          speedMps: 0,
          headingDegrees: 0,
          timestamp: DateTime(2026, 6, 1, 12),
        ),
      );

      final CheckInController controller = CheckInController(
        circles: services.circles,
        tracker: services.tracker,
        locationSource: mem.location,
        geocoding: services.backends.geocoding,
        nearbyPlaces: mem.nearbyPlaces,
        events: mem.events,
        rastros: services.rastros,
      );
      addTearDown(controller.dispose);

      await controller.initialize();
      controller.setCustomPlaceName('Meu Escritório Secreto');
      expect(controller.selectedPlace?.name, 'Meu Escritório Secreto');
      expect(controller.selectedPlace?.coordinate, realCoord);

      final CircleEvent? first = await controller.publish();
      final CircleEvent? duplicate = await controller.publish();
      expect(first, isNotNull);
      expect(duplicate, isNull);
      expect(first!.coordinate, realCoord);
      expect(first.placeName, 'Meu Escritório Secreto');
    },
  );

  test(
    'Place model supports category, optional schedule, backward compatibility, and GeofenceEngine safeguards',
    () {
      // Compatibilidade com registro antigo sem category/schedule.
      final Place legacy = Place.fromMap(<String, dynamic>{
        'id': 'p0',
        'circleId': 'c1',
        'name': 'Antigo',
        'lat': -23.56,
        'lng': -46.65,
        'radius': 150,
        'createdBy': 'u1',
        'createdAt': DateTime(2026, 1, 1).millisecondsSinceEpoch,
      });
      expect(legacy.category, PlaceCategory.other);
      expect(legacy.schedule, isNull);
      expect(legacy.isMonitoringActiveAt(DateTime(2026, 6, 1, 3, 0)), isTrue);

      final Place scheduled = Place(
        id: 'p1',
        circleId: 'c1',
        name: 'Trabalho',
        center: const GeoCoordinate(-23.56, -46.65),
        radiusMeters: 150,
        category: PlaceCategory.work,
        schedule: const PlaceSchedule(
          daysOfWeek: <int>[1, 2, 3, 4, 5],
          startMinute: 8 * 60,
          endMinute: 18 * 60,
        ),
        createdBy: 'u1',
        createdAt: DateTime(2026, 1, 1),
      );

      final Place roundTrip = Place.fromMap(scheduled.toMap());
      expect(roundTrip.category, PlaceCategory.work);
      expect(roundTrip.schedule?.daysOfWeek, <int>[1, 2, 3, 4, 5]);

      // Segunda-feira 10:00 -> ativo; Domingo 10:00 -> inativo.
      expect(scheduled.isMonitoringActiveAt(DateTime(2026, 6, 1, 10, 0)), isTrue);
      expect(scheduled.isMonitoringActiveAt(DateTime(2026, 6, 7, 10, 0)), isFalse);

      final GeofenceEngine engine = GeofenceEngine(
        exitBufferMeters: 50,
        transitionCooldown: const Duration(minutes: 2),
      );
      const GeoCoordinate outside = GeoCoordinate(-23.57, -46.65);
      const GeoCoordinate inside = GeoCoordinate(-23.56, -46.65);

      engine.prime(outside, <Place>[scheduled]);

      // Fora do horário (domingo): não gera alerta.
      expect(
        engine.update(
          inside,
          10,
          <Place>[scheduled],
          now: DateTime(2026, 6, 7, 10, 0),
        ),
        isEmpty,
      );

      // Re-prime fora e entra na segunda-feira 10:00 -> gera entrada.
      engine.prime(outside, <Place>[scheduled]);
      final List<GeofenceTransition> enter = engine.update(
        inside,
        10,
        <Place>[scheduled],
        now: DateTime(2026, 6, 1, 10, 0),
      );
      expect(enter, hasLength(1));
      expect(enter.single.type, GeofenceTransitionType.enter);

      // Sai e reentra imediatamente dentro do cooldown de 2 min -> segunda entrada suprimida.
      final List<GeofenceTransition> exit = engine.update(
        outside,
        10,
        <Place>[scheduled],
        now: DateTime(2026, 6, 1, 10, 1),
      );
      expect(exit, hasLength(1));
      expect(exit.single.type, GeofenceTransitionType.exit);

      final List<GeofenceTransition> duplicateEnter = engine.update(
        inside,
        10,
        <Place>[scheduled],
        now: DateTime(2026, 6, 1, 10, 1, 30),
      );
      expect(duplicateEnter, isEmpty);
    },
  );

  testWidgets(
    'Rastro preview stage shows minimalist transparent borderless comment field above Groups and Publish, and Reels displays caption',
    (WidgetTester tester) async {
      final (MemoryBackends _, AppServices services, Circle circle) =
          await _buildSignedInServices();
      addTearDown(services.dispose);

      await tester.pumpWidget(
        _wrapApp(
          services,
          const RastroRecordScreen(
            initialPreviewForTest: CompressedRastroVideo(
              outputPath: '/tmp/fake.mp4',
              durationMs: 3000,
              width: 720,
              height: 1280,
              fps: 15,
              bitrateBps: 900000,
              sizeBytes: 400000,
              processingMs: 120,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      final Finder commentFinder = find.byKey(
        const ValueKey<String>('rastro-comment-field'),
      );
      final Finder groupPicker = find.byKey(
        const ValueKey<String>('rastro-group-picker'),
      );
      final Finder publishButton = find.byKey(
        const ValueKey<String>('rastro-publish-button'),
      );

      expect(commentFinder, findsOneWidget);
      expect(groupPicker, findsOneWidget);
      expect(publishButton, findsOneWidget);

      final TextField field = tester.widget<TextField>(commentFinder);
      expect(field.decoration?.hintText, 'Adicione um comentário');
      expect(field.decoration?.filled, isFalse);
      expect(field.decoration?.fillColor, Colors.transparent);
      expect(field.decoration?.border, InputBorder.none);
      expect(field.decoration?.enabledBorder, InputBorder.none);
      expect(field.decoration?.focusedBorder, InputBorder.none);

      // Campo de comentário fica imediatamente acima dos botões Grupos e Publicar.
      expect(
        tester.getRect(commentFinder).bottom,
        lessThan(tester.getRect(groupPicker).top),
      );
      expect(
        tester.getRect(commentFinder).bottom,
        lessThan(tester.getRect(publishButton).top),
      );

      // Visualização do Rastro exibe o comentário quando informado.
      final Rastro published = await services.rastros.publishVideo(
        bytes: Uint8List.fromList(<int>[1, 2, 3, 4]),
        duration: const Duration(seconds: 3),
        circleId: circle.id,
        caption: 'Chegando agora!',
        placeName: 'Av. Paulista',
      );
      expect(published.caption, 'Chegando agora!');

      await tester.pumpWidget(
        _wrapApp(
          services,
          RastroReelsScreen(
            initialPlaylist: <Rastro>[published],
            initialIndex: 0,
            videoBuilder: (_, _, _, _) => const ColoredBox(color: Colors.black),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.byKey(ValueKey<String>('rastro-caption-${published.id}')),
        findsOneWidget,
      );
      expect(find.text('Chegando agora!'), findsOneWidget);
    },
  );
}
