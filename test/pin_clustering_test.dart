import 'package:bruci/core/utils/geo.dart';
import 'package:bruci/domain/map/pin_clustering.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const GeoCoordinate origin = GeoCoordinate(-23.5505, -46.6333);

  ClusterPin pin(String id, GeoCoordinate at, {bool self = false, bool pinned = false}) =>
      ClusterPin(id: id, coordinate: at, isSelf: self, pinned: pinned);

  group('PinClustering.cluster', () {
    test('pins that overlap on screen merge, far ones stay single', () {
      final List<PinCluster> out = PinClustering.cluster(
        <ClusterPin>[
          pin('a', origin),
          pin('b', origin.offset(30, 90)),
          pin('c', origin.offset(50000, 0)),
        ],
        zoom: 15,
        radiusPx: 56,
      );
      expect(out, hasLength(2));
      expect(out.firstWhere((PinCluster c) => c.ids.contains('a')).ids, unorderedEquals(<String>['a', 'b']));
      expect(out.firstWhere((PinCluster c) => c.ids.contains('c')).isSingle, isTrue);
    });

    test('zooming in splits the same pins apart', () {
      final List<ClusterPin> pins = <ClusterPin>[pin('a', origin), pin('b', origin.offset(100, 90))];
      expect(PinClustering.cluster(pins, zoom: 12, radiusPx: 56), hasLength(1));
      expect(PinClustering.cluster(pins, zoom: 18, radiusPx: 56), hasLength(2));
    });

    test('self leads the cluster and sets containsSelf; centroid is the mean', () {
      final GeoCoordinate other = origin.offset(10, 0);
      final PinCluster c = PinClustering.cluster(
        <ClusterPin>[pin('a', other), pin('z', origin, self: true)],
        zoom: 15,
        radiusPx: 56,
      ).single;
      expect(c.ids.first, 'z');
      expect(c.containsSelf, isTrue);
      expect(c.centroid.latitude, closeTo((origin.latitude + other.latitude) / 2, 1e-9));
    });

    test('a pinned (selected) pin never joins a cluster', () {
      final List<PinCluster> out = PinClustering.cluster(
        <ClusterPin>[pin('a', origin, pinned: true), pin('b', origin.offset(5, 0))],
        zoom: 15,
        radiusPx: 56,
      );
      expect(out, hasLength(2));
    });

    test('result does not depend on input order', () {
      final List<ClusterPin> pins = <ClusterPin>[
        pin('a', origin),
        pin('b', origin.offset(20, 0)),
        pin('c', origin.offset(40, 0)),
      ];
      final List<String> forward = PinClustering.cluster(pins, zoom: 15, radiusPx: 56).map((PinCluster c) => c.key).toList();
      final List<String> backward =
          PinClustering.cluster(pins.reversed.toList(), zoom: 15, radiusPx: 56).map((PinCluster c) => c.key).toList();
      expect(forward, backward);
    });
  });

  group('PinClustering.fan', () {
    test('spreads members evenly around the centroid', () {
      final PinCluster c = PinClustering.cluster(
        <ClusterPin>[pin('a', origin), pin('b', origin), pin('c', origin)],
        zoom: 18,
        radiusPx: 56,
      ).single;
      final Map<String, GeoCoordinate> spots = PinClustering.fan(c, zoom: 18, radiusPx: 44);
      final double expectedMeters = 44 * PinClustering.metersPerPixel(origin.latitude, 18);
      for (final GeoCoordinate s in spots.values) {
        expect(s.distanceTo(c.centroid), closeTo(expectedMeters, 0.5));
      }
      expect(spots['a']!.distanceTo(spots['b']!), greaterThan(expectedMeters));
    });
  });

  group('PinClustering.focusGroup', () {
    test('frames the biggest group when members are far apart', () {
      final GeoCoordinate far = origin.offset(800000, 45);
      final List<ClusterPin> group = PinClustering.focusGroup(
        <ClusterPin>[
          pin('a', origin),
          pin('b', origin.offset(2000, 0)),
          pin('c', origin.offset(4000, 0)),
          pin('d', far, self: true),
        ],
        linkMeters: 100000,
      );
      expect(group.map((ClusterPin p) => p.id), unorderedEquals(<String>['a', 'b', 'c']));
    });

    test('a tie goes to the group that has the signed-in member', () {
      final GeoCoordinate far = origin.offset(800000, 45);
      final List<ClusterPin> group = PinClustering.focusGroup(
        <ClusterPin>[pin('a', origin), pin('b', far, self: true)],
        linkMeters: 100000,
      );
      expect(group.single.id, 'b');
    });

    test('everyone close together is one group', () {
      final List<ClusterPin> pins = <ClusterPin>[pin('a', origin), pin('b', origin.offset(30000, 0))];
      expect(PinClustering.focusGroup(pins, linkMeters: 100000), hasLength(2));
    });

    test('a chain of nearby members stays together', () {
      final List<ClusterPin> pins = <ClusterPin>[
        pin('a', origin),
        pin('b', origin.offset(80000, 0)),
        pin('c', origin.offset(160000, 0)),
      ];
      expect(PinClustering.focusGroup(pins, linkMeters: 100000), hasLength(3));
    });
  });
}
