import 'package:bruci/core/utils/geo.dart';
import 'package:bruci/data/models/member_location.dart';
import 'package:bruci/domain/privacy/sharing_level.dart';
import 'package:flutter_test/flutter_test.dart';

MemberLocation _loc(double lat, double lng) => MemberLocation(
  coordinate: GeoCoordinate(lat, lng),
  accuracyMeters: 5,
  speedMps: 12,
  headingDegrees: 90,
  timestamp: DateTime(2026, 1, 1, 10),
  since: DateTime(2026, 1, 1, 9),
  batteryLevel: 80,
  address: 'Rua X, 10',
  placeId: 'p1',
  placeName: 'Casa',
);

void main() {
  group('LocationObfuscator', () {
    test('approximate is far from exact only by less than a cell and hides identifiers', () {
      final MemberLocation exact = _loc(-23.55052, -46.63331);
      final MemberLocation a = LocationObfuscator.approximate(exact);
      expect(a.coordinate.distanceTo(exact.coordinate), lessThan(800));
      expect(a.address, isNull);
      expect(a.placeId, isNull);
      expect(a.placeName, isNull);
      expect(a.headingDegrees, isNull);
      expect(a.speedMps, 0);
      expect(a.batteryLevel, 80, reason: 'basic battery stays visible');
      expect(a.accuracyMeters, greaterThanOrEqualTo(500));
    });

    test('nearby fixes in the same cell give the identical point (no triangulation)', () {
      final GeoCoordinate p1 = LocationObfuscator.snap(const GeoCoordinate(-23.5505, -46.6333));
      final GeoCoordinate p2 = LocationObfuscator.snap(const GeoCoordinate(-23.5507, -46.6331));
      expect(p1.latitude, p2.latitude);
      expect(p1.longitude, p2.longitude);
    });
  });

  group('SharingPrefs', () {
    test('an explicit per-connection restriction wins over the default', () {
      const SharingPrefs p = SharingPrefs();
      expect(p.levelFor('bia'), SharingLevel.exact);
      final SharingPrefs q = p.withLevel('bia', SharingLevel.none).withLevel('caio', SharingLevel.approximate);
      expect(q.levelFor('bia'), SharingLevel.none);
      expect(q.levelFor('caio'), SharingLevel.approximate);
      expect(q.levelFor('dani'), SharingLevel.exact);
    });

    test('round trip through maps keeps levels and temporary window', () {
      final SharingPrefs p = const SharingPrefs()
          .withLevel('bia', SharingLevel.none)
          .withTemporary(
            TemporarySharing(
              groupIds: const <String>['g1'],
              until: DateTime.fromMillisecondsSinceEpoch(1000),
              previous: const <String, bool>{'g1': false},
            ),
          );
      final SharingPrefs r = SharingPrefs.fromMap(p.toMap());
      expect(r.levelFor('bia'), SharingLevel.none);
      expect(r.temporary!.groupIds, <String>['g1']);
      expect(r.temporary!.previous['g1'], false);
      expect(r.temporary!.isExpiredAt(DateTime.fromMillisecondsSinceEpoch(1000)), isTrue);
      expect(r.temporary!.isExpiredAt(DateTime.fromMillisecondsSinceEpoch(999)), isFalse);
    });

    test('unknown values fall back to the default instead of crashing', () {
      final SharingPrefs r = SharingPrefs.fromMap(<String, dynamic>{'defaultLevel': 'wat', 'levels': 5});
      expect(r.defaultLevel, SharingLevel.exact);
      expect(r.levels, isEmpty);
    });
  });
}
