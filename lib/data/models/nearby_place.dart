import '../../core/utils/geo.dart';
import '../../core/utils/map_reader.dart';

/// Sugestão de lugar próximo ou pesquisado para o fluxo de Check-in (adaptado do Passport Flutter).
class NearbyPlace {
  const NearbyPlace({
    required this.id,
    required this.name,
    required this.coordinate,
    this.category,
    this.distanceMeters,
    this.address,
    this.isCustom = false,
  });

  final String id;
  final String name;
  final String? category;
  final GeoCoordinate coordinate;
  final double? distanceMeters;
  final String? address;
  final bool isCustom;

  NearbyPlace copyWith({
    String? id,
    String? name,
    String? category,
    GeoCoordinate? coordinate,
    double? distanceMeters,
    String? address,
    bool? isCustom,
  }) => NearbyPlace(
    id: id ?? this.id,
    name: name ?? this.name,
    category: category ?? this.category,
    coordinate: coordinate ?? this.coordinate,
    distanceMeters: distanceMeters ?? this.distanceMeters,
    address: address ?? this.address,
    isCustom: isCustom ?? this.isCustom,
  );

  Map<String, dynamic> toMap() => <String, dynamic>{
    'id': id,
    'name': name,
    if (category != null) 'category': category,
    ...coordinate.toMap(),
    if (distanceMeters != null) 'distanceMeters': distanceMeters,
    if (address != null) 'address': address,
    'isCustom': isCustom,
  };

  static NearbyPlace fromMap(Map<String, dynamic> map) => NearbyPlace(
    id: map.str('id'),
    name: map.str('name'),
    category: map.strOrNull('category'),
    coordinate: GeoCoordinate.fromMap(map),
    distanceMeters: map.dblOrNull('distanceMeters'),
    address: map.strOrNull('address'),
    isCustom: map.boolean('isCustom'),
  );
}
