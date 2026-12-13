import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart' as geo;

import '../../core/utils/geo.dart';

/// A search result when adding a place.
class AddressMatch {
  const AddressMatch(this.coordinate, this.label);

  final GeoCoordinate coordinate;
  final String label;
}

/// Street addresses for coordinates and coordinates for typed addresses,
/// using the operating system's geocoder (no API key).
abstract interface class GeocodingService {
  Future<String?> addressFor(GeoCoordinate coordinate);

  Future<List<AddressMatch>> search(String query);
}

class PlatformGeocodingService implements GeocodingService {
  final geo.Geocoding _geocoder = geo.Geocoding();
  final Map<String, String> _cache = <String, String>{};

  String _key(GeoCoordinate c) => '${c.latitude.toStringAsFixed(4)},${c.longitude.toStringAsFixed(4)}';

  @override
  Future<String?> addressFor(GeoCoordinate coordinate) async {
    final String key = _key(coordinate);
    final String? cached = _cache[key];
    if (cached != null) return cached;
    try {
      final List<geo.Placemark> marks =
          await _geocoder.placemarkFromCoordinates(coordinate.latitude, coordinate.longitude);
      if (marks.isEmpty) return null;
      final String label = _format(marks.first);
      if (label.isEmpty) return null;
      _cache[key] = label;
      return label;
    } on Object catch (e) {
      debugPrint('Reverse geocoding unavailable: $e');
      return null;
    }
  }

  @override
  Future<List<AddressMatch>> search(String query) async {
    if (query.trim().isEmpty) return const <AddressMatch>[];
    try {
      final List<geo.Location> results = await _geocoder.locationFromAddress(query.trim());
      final List<AddressMatch> matches = <AddressMatch>[];
      for (final geo.Location l in results.take(5)) {
        final GeoCoordinate c = GeoCoordinate(l.latitude, l.longitude);
        matches.add(AddressMatch(c, await addressFor(c) ?? query.trim()));
      }
      return matches;
    } on Object catch (e) {
      debugPrint('Address search unavailable: $e');
      return const <AddressMatch>[];
    }
  }

  String _format(geo.Placemark p) {
    final String street = <String?>[p.subThoroughfare, p.thoroughfare]
        .whereType<String>()
        .where((String s) => s.isNotEmpty)
        .join(' ');
    return <String?>[street.isEmpty ? p.name : street, p.locality]
        .whereType<String>()
        .where((String s) => s.isNotEmpty)
        .join(', ');
  }
}

/// No-op geocoder for tests.
class NoGeocodingService implements GeocodingService {
  const NoGeocodingService();

  @override
  Future<String?> addressFor(GeoCoordinate coordinate) async => null;

  @override
  Future<List<AddressMatch>> search(String query) async => const <AddressMatch>[];
}
