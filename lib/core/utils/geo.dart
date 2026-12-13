import 'dart:math' as math;

/// A latitude/longitude pair independent of any map or backend package.
class GeoCoordinate {
  const GeoCoordinate(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  static const double _earthRadiusMeters = 6371000;

  /// Great-circle distance in meters (haversine).
  double distanceTo(GeoCoordinate other) {
    final double dLat = _rad(other.latitude - latitude);
    final double dLng = _rad(other.longitude - longitude);
    final double a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(_rad(latitude)) *
            math.cos(_rad(other.latitude)) *
            math.pow(math.sin(dLng / 2), 2);
    return 2 * _earthRadiusMeters * math.asin(math.min(1, math.sqrt(a)));
  }

  /// Returns the coordinate reached by moving [meters] along [bearingDegrees].
  GeoCoordinate offset(double meters, double bearingDegrees) {
    final double delta = meters / _earthRadiusMeters;
    final double theta = _rad(bearingDegrees);
    final double phi1 = _rad(latitude);
    final double lambda1 = _rad(longitude);
    final double phi2 = math.asin(math.sin(phi1) * math.cos(delta) +
        math.cos(phi1) * math.sin(delta) * math.cos(theta));
    final double lambda2 = lambda1 +
        math.atan2(math.sin(theta) * math.sin(delta) * math.cos(phi1),
            math.cos(delta) - math.sin(phi1) * math.sin(phi2));
    return GeoCoordinate(_deg(phi2), _deg(lambda2));
  }

  static double _rad(double deg) => deg * math.pi / 180;
  static double _deg(double rad) => rad * 180 / math.pi;

  Map<String, dynamic> toMap() => <String, dynamic>{'lat': latitude, 'lng': longitude};

  static GeoCoordinate fromMap(Map<String, dynamic> map) => GeoCoordinate(
        (map['lat'] as num).toDouble(),
        (map['lng'] as num).toDouble(),
      );

  @override
  bool operator ==(Object other) =>
      other is GeoCoordinate && other.latitude == latitude && other.longitude == longitude;

  @override
  int get hashCode => Object.hash(latitude, longitude);

  @override
  String toString() => '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';
}
