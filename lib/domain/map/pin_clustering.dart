import 'dart:math' as math;

import '../../core/utils/geo.dart';

/// One member pin as the clustering sees it.
class ClusterPin {
  const ClusterPin({required this.id, required this.coordinate, this.isSelf = false, this.pinned = false});

  final String id;
  final GeoCoordinate coordinate;

  /// The signed-in member: kept first inside a cluster.
  final bool isSelf;

  /// Never merged into a cluster (the selected member).
  final bool pinned;
}

/// A group of pins drawn as one. A single pin is a cluster of one.
class PinCluster {
  const PinCluster({required this.ids, required this.centroid, required this.containsSelf});

  final List<String> ids;
  final GeoCoordinate centroid;
  final bool containsSelf;

  bool get isSingle => ids.length == 1;

  /// Stable key: same members, same key.
  String get key => (List<String>.of(ids)..sort()).join('|');
}

/// Pure geometry for grouping pins that would overlap on screen and for
/// picking which part of the circle to frame. Estimated values live in
/// `MapTokens`; see MECHANICS.md.
abstract final class PinClustering {
  static const double _tile = 256;

  /// Web-mercator world pixels at [zoom] (256 px tiles).
  static ({double x, double y}) project(GeoCoordinate c, double zoom) {
    final double scale = _tile * math.pow(2, zoom).toDouble();
    final double lat = c.latitude.clamp(-85.05112878, 85.05112878).toDouble();
    final double sinLat = math.sin(lat * math.pi / 180);
    final double x = (c.longitude + 180) / 360 * scale;
    final double y = (0.5 - math.log((1 + sinLat) / (1 - sinLat)) / (4 * math.pi)) * scale;
    return (x: x, y: y);
  }

  /// Metres covered by one screen pixel at [latitude] and [zoom].
  static double metersPerPixel(double latitude, double zoom) =>
      156543.03392 * math.cos(latitude * math.pi / 180) / math.pow(2, zoom);

  /// Greedy grouping: the first unassigned pin (self first, then by id) takes
  /// every unassigned pin within [radiusPx] of it. Deterministic, so pins do
  /// not swap clusters between frames.
  static List<PinCluster> cluster(List<ClusterPin> pins, {required double zoom, required double radiusPx}) {
    final List<ClusterPin> order = List<ClusterPin>.of(pins)
      ..sort((ClusterPin a, ClusterPin b) {
        if (a.isSelf != b.isSelf) return a.isSelf ? -1 : 1;
        return a.id.compareTo(b.id);
      });
    final Map<String, ({double x, double y})> projected = <String, ({double x, double y})>{
      for (final ClusterPin p in order) p.id: project(p.coordinate, zoom),
    };
    final Set<String> taken = <String>{};
    final List<PinCluster> out = <PinCluster>[];
    for (final ClusterPin seed in order) {
      if (taken.contains(seed.id)) continue;
      final List<ClusterPin> group = <ClusterPin>[seed];
      taken.add(seed.id);
      if (!seed.pinned) {
        final ({double x, double y}) s = projected[seed.id]!;
        for (final ClusterPin other in order) {
          if (taken.contains(other.id) || other.pinned) continue;
          final ({double x, double y}) o = projected[other.id]!;
          if (math.sqrt(math.pow(s.x - o.x, 2) + math.pow(s.y - o.y, 2)) <= radiusPx) {
            group.add(other);
            taken.add(other.id);
          }
        }
      }
      out.add(_build(group));
    }
    return out;
  }

  static PinCluster _build(List<ClusterPin> group) {
    double lat = 0;
    double lng = 0;
    for (final ClusterPin p in group) {
      lat += p.coordinate.latitude;
      lng += p.coordinate.longitude;
    }
    return PinCluster(
      ids: group.map((ClusterPin p) => p.id).toList(),
      centroid: GeoCoordinate(lat / group.length, lng / group.length),
      containsSelf: group.any((ClusterPin p) => p.isSelf),
    );
  }

  /// Positions for the members of a cluster fanned around its centroid
  /// (clockwise from the top), used at the highest zooms.
  static Map<String, GeoCoordinate> fan(PinCluster cluster, {required double zoom, required double radiusPx}) {
    final double meters = radiusPx * metersPerPixel(cluster.centroid.latitude, zoom);
    final int n = cluster.ids.length;
    return <String, GeoCoordinate>{
      for (int i = 0; i < n; i++) cluster.ids[i]: cluster.centroid.offset(meters, 360 / n * i),
    };
  }

  /// The pins to frame when showing the whole circle: the biggest group of
  /// pins that are within [linkMeters] of each other. Ties favour the group
  /// with the signed-in member, then the first by id. The signed-in member
  /// is not required to be in it.
  static List<ClusterPin> focusGroup(List<ClusterPin> pins, {required double linkMeters}) {
    if (pins.length < 2) return pins;
    final List<ClusterPin> order = List<ClusterPin>.of(pins)
      ..sort((ClusterPin a, ClusterPin b) => a.id.compareTo(b.id));
    final Set<String> taken = <String>{};
    List<ClusterPin>? best;
    bool bestHasSelf = false;
    for (final ClusterPin seed in order) {
      if (taken.contains(seed.id)) continue;
      // Single-link grouping so a chain of nearby members stays together.
      final List<ClusterPin> group = <ClusterPin>[seed];
      taken.add(seed.id);
      for (int i = 0; i < group.length; i++) {
        for (final ClusterPin other in order) {
          if (taken.contains(other.id)) continue;
          if (group[i].coordinate.distanceTo(other.coordinate) <= linkMeters) {
            group.add(other);
            taken.add(other.id);
          }
        }
      }
      final bool hasSelf = group.any((ClusterPin p) => p.isSelf);
      if (best == null || group.length > best.length || (group.length == best.length && hasSelf && !bestHasSelf)) {
        best = group;
        bestHasSelf = hasSelf;
      }
    }
    return best!;
  }
}
