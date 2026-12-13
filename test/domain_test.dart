import 'dart:math';

import 'package:bruci/core/utils/geo.dart';
import 'package:bruci/data/models/location_point.dart';
import 'package:bruci/data/models/place.dart';
import 'package:bruci/domain/circles/invite_code.dart';
import 'package:bruci/domain/geofence/geofence_engine.dart';
import 'package:bruci/domain/history/history_timeline.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const GeoCoordinate home = GeoCoordinate(-23.5505, -46.6333);
  final Place place = Place(
    id: 'p1',
    circleId: 'c1',
    name: 'Home',
    center: home,
    radiusMeters: 100,
    createdBy: 'u1',
    createdAt: DateTime(2026),
  );

  group('GeoCoordinate', () {
    test('offset and distance agree', () {
      final GeoCoordinate moved = home.offset(500, 90);
      expect(home.distanceTo(moved), closeTo(500, 1));
    });
  });

  group('GeofenceEngine', () {
    test('first fix primes without alerts, then enter and exit with hysteresis', () {
      final GeofenceEngine engine = GeofenceEngine();
      expect(engine.update(home.offset(300, 0), 10, <Place>[place]), isEmpty);
      final List<GeofenceTransition> enter = engine.update(home.offset(50, 0), 10, <Place>[place]);
      expect(enter.single.type, GeofenceTransitionType.enter);
      // Just outside the radius but inside the exit buffer: still inside.
      expect(engine.update(home.offset(130, 0), 10, <Place>[place]), isEmpty);
      final List<GeofenceTransition> exit = engine.update(home.offset(200, 0), 10, <Place>[place]);
      expect(exit.single.type, GeofenceTransitionType.exit);
    });

    test('inaccurate fixes are ignored', () {
      final GeofenceEngine engine = GeofenceEngine()..prime(home.offset(300, 0), <Place>[place]);
      expect(engine.update(home, 500, <Place>[place]), isEmpty);
    });
  });

  group('InviteCode', () {
    test('generates six unambiguous characters', () {
      final String code = InviteCode.generate(Random(1));
      expect(code, hasLength(6));
      expect(code, isNot(contains('0')));
      expect(InviteCode.isWellFormed(code), isTrue);
    });

    test('normalises user input and displays two groups', () {
      expect(InviteCode.normalize(' abc-def '), 'ABCDEF');
      expect(InviteCode.display('abcdef'), 'ABC-DEF');
      expect(InviteCode.isWellFormed('ABC-DE'), isFalse);
    });
  });

  group('HistoryTimelineBuilder', () {
    test('splits stays and trips', () {
      final DateTime t0 = DateTime(2026, 1, 1, 8);
      final List<LocationPoint> points = <LocationPoint>[
        for (int i = 0; i < 4; i++) _point('a$i', home, t0.add(Duration(minutes: i * 5))),
        for (int i = 1; i <= 5; i++) _point('m$i', home.offset(i * 400.0, 0), t0.add(Duration(minutes: 20 + i))),
        for (int i = 0; i < 4; i++) _point('b$i', home.offset(2400, 0), t0.add(Duration(minutes: 30 + i * 5))),
      ];
      final List<TimelineEntry> entries = const HistoryTimelineBuilder().build(points, <Place>[place]);
      expect(entries.whereType<TimelineStay>(), hasLength(2));
      expect(entries.whereType<TimelineTrip>(), hasLength(1));
      expect(entries.last, isA<TimelineStay>());
      expect((entries.last as TimelineStay).place?.id, 'p1');
    });
  });
}

LocationPoint _point(String id, GeoCoordinate c, DateTime t) =>
    LocationPoint(id: id, coordinate: c, accuracyMeters: 10, speedMps: 0, timestamp: t);
