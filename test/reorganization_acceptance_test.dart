
import 'package:bruci/app/app_scope.dart';
import 'package:bruci/app/app_services.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/design/app_theme.dart';
import 'package:bruci/core/l10n/generated/app_localizations.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/core/utils/geo.dart';
import 'package:bruci/data/models/app_settings.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/data/models/circle.dart';
import 'package:bruci/data/models/place.dart';
import 'package:bruci/domain/geofence/geofence_engine.dart';
import 'package:bruci/features/map/location_tab.dart';
import 'package:bruci/services/location/location_source.dart';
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
}
