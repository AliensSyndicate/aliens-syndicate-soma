import '../../core/utils/geo.dart';
import '../../core/utils/map_reader.dart';

/// A named area (geofence) shared by a circle.
class Place {
  const Place({
    required this.id,
    required this.circleId,
    required this.name,
    required this.center,
    required this.radiusMeters,
    this.address,
    required this.createdBy,
    required this.createdAt,
  });

  final String id;
  final String circleId;
  final String name;
  final GeoCoordinate center;
  final double radiusMeters;
  final String? address;
  final String createdBy;
  final DateTime createdAt;

  bool contains(GeoCoordinate point) => center.distanceTo(point) <= radiusMeters;

  Place copyWith({
    String? name,
    GeoCoordinate? center,
    double? radiusMeters,
    String? address,
  }) =>
      Place(
        id: id,
        circleId: circleId,
        name: name ?? this.name,
        center: center ?? this.center,
        radiusMeters: radiusMeters ?? this.radiusMeters,
        address: address ?? this.address,
        createdBy: createdBy,
        createdAt: createdAt,
      );

  Map<String, dynamic> toMap() => <String, dynamic>{
        'id': id,
        'circleId': circleId,
        'name': name,
        ...center.toMap(),
        'radius': radiusMeters,
        'address': address,
        'createdBy': createdBy,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  static Place fromMap(Map<String, dynamic> map) => Place(
        id: map.str('id'),
        circleId: map.str('circleId'),
        name: map.str('name'),
        center: GeoCoordinate.fromMap(map),
        radiusMeters: map.dbl('radius', 150),
        address: map.strOrNull('address'),
        createdBy: map.str('createdBy'),
        createdAt: map.time('createdAt'),
      );
}
