import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../core/utils/geo.dart';
import '../../data/models/nearby_place.dart';
import '../geocoding/geocoding_service.dart';

/// Descobre estabelecimentos e endereços próximos para o fluxo de Check-in.
abstract interface class NearbyPlacesService {
  Future<List<NearbyPlace>> fetchNearby(
    GeoCoordinate coordinate, {
    double radiusMeters = 500,
    String language = 'pt',
    bool forceRefresh = false,
  });

  Future<List<NearbyPlace>> searchPlaces(
    String query, {
    GeoCoordinate? near,
    String language = 'pt',
  });
}

class _CachedNearbyEntry {
  const _CachedNearbyEntry({
    required this.coordinate,
    required this.radiusMeters,
    required this.cachedAt,
    required this.places,
  });

  final GeoCoordinate coordinate;
  final double radiusMeters;
  final DateTime cachedAt;
  final List<NearbyPlace> places;
}

/// Implementação baseada em OpenStreetMap (Overpass + Nominatim) com cache local
/// de 5 minutos / 100 m (política adaptada do CheckinCacheService do Passport Flutter)
/// e fallback para [GeocodingService] nativo.
class OpenStreetMapNearbyPlacesService implements NearbyPlacesService {
  OpenStreetMapNearbyPlacesService({
    required GeocodingService geocoding,
    DateTime Function()? clock,
  }) : _geocoding = geocoding,
       _clock = clock ?? DateTime.now;

  static const Duration cacheTtl = Duration(minutes: 5);
  static const double maxCacheDisplacementMeters = 100;
  static const int maxNearbyResults = 25;
  static const Duration _requestTimeout = Duration(seconds: 6);
  static const String _userAgent = 'BruciApp/1.0 (https://alienssyndicate.com)';

  final GeocodingService _geocoding;
  final DateTime Function() _clock;
  _CachedNearbyEntry? _cache;

  @override
  Future<List<NearbyPlace>> fetchNearby(
    GeoCoordinate coordinate, {
    double radiusMeters = 500,
    String language = 'pt',
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh) {
      final List<NearbyPlace>? cached = _readCache(coordinate, radiusMeters);
      if (cached != null) return cached;
    }

    final List<NearbyPlace> places = await _queryOverpass(
      coordinate,
      radiusMeters: radiusMeters,
    );
    _cache = _CachedNearbyEntry(
      coordinate: coordinate,
      radiusMeters: radiusMeters,
      cachedAt: _clock(),
      places: places,
    );
    return places;
  }

  @override
  Future<List<NearbyPlace>> searchPlaces(
    String query, {
    GeoCoordinate? near,
    String language = 'pt',
  }) async {
    final String trimmed = query.trim();
    if (trimmed.isEmpty) return const <NearbyPlace>[];

    final List<NearbyPlace> remote = await _queryNominatim(
      trimmed,
      near: near,
      language: language,
    );
    if (remote.isNotEmpty) return remote;

    final List<AddressMatch> fallback = await _geocoding.search(trimmed);
    return <NearbyPlace>[
      for (int i = 0; i < fallback.length; i++)
        NearbyPlace(
          id: 'geo-$i-${fallback[i].coordinate.latitude.toStringAsFixed(4)}',
          name: fallback[i].label,
          coordinate: fallback[i].coordinate,
          distanceMeters: near?.distanceTo(fallback[i].coordinate),
          address: fallback[i].label,
        ),
    ];
  }

  List<NearbyPlace>? _readCache(GeoCoordinate coordinate, double radiusMeters) {
    final _CachedNearbyEntry? entry = _cache;
    if (entry == null) return null;
    if (_clock().difference(entry.cachedAt) > cacheTtl) {
      _cache = null;
      return null;
    }
    if ((entry.radiusMeters - radiusMeters).abs() > 1.0) return null;
    if (entry.coordinate.distanceTo(coordinate) > maxCacheDisplacementMeters) {
      return null;
    }
    return entry.places;
  }

  Future<List<NearbyPlace>> _queryOverpass(
    GeoCoordinate coordinate, {
    required double radiusMeters,
  }) async {
    final int radius = radiusMeters.round().clamp(50, 1500);
    final String lat = coordinate.latitude.toStringAsFixed(6);
    final String lng = coordinate.longitude.toStringAsFixed(6);
    final String query =
        '[out:json][timeout:5];('
        'nwr["name"]["amenity"](around:$radius,$lat,$lng);'
        'nwr["name"]["shop"](around:$radius,$lat,$lng);'
        'nwr["name"]["leisure"](around:$radius,$lat,$lng);'
        'nwr["name"]["tourism"](around:$radius,$lat,$lng);'
        ');out center $maxNearbyResults;';
    final HttpClient client = HttpClient()..connectionTimeout = _requestTimeout;
    try {
      final HttpClientRequest request = await client
          .postUrl(Uri.https('overpass-api.de', '/api/interpreter'))
          .timeout(_requestTimeout);
      request.headers.set(HttpHeaders.userAgentHeader, _userAgent);
      request.headers.contentType = ContentType(
        'application',
        'x-www-form-urlencoded',
        charset: 'utf-8',
      );
      request.write('data=${Uri.encodeQueryComponent(query)}');
      final HttpClientResponse response =
          await request.close().timeout(_requestTimeout);
      if (response.statusCode != 200) return const <NearbyPlace>[];
      final String raw =
          await response.transform(utf8.decoder).join().timeout(_requestTimeout);
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return const <NearbyPlace>[];
      final List<dynamic> elements =
          decoded['elements'] as List<dynamic>? ?? const <dynamic>[];
      final Set<String> seenNames = <String>{};
      final List<NearbyPlace> places = <NearbyPlace>[];
      for (final dynamic item in elements) {
        if (item is! Map<String, dynamic>) continue;
        final NearbyPlace? parsed = _parseOverpassElement(item, coordinate);
        if (parsed == null) continue;
        final String key = parsed.name.toLowerCase();
        if (!seenNames.add(key)) continue;
        places.add(parsed);
      }
      places.sort(
        (NearbyPlace a, NearbyPlace b) =>
            (a.distanceMeters ?? double.infinity).compareTo(
              b.distanceMeters ?? double.infinity,
            ),
      );
      return places.take(maxNearbyResults).toList();
    } on Object catch (e) {
      debugPrint('Nearby places lookup failed: $e');
      return const <NearbyPlace>[];
    } finally {
      client.close(force: true);
    }
  }

  NearbyPlace? _parseOverpassElement(
    Map<String, dynamic> element,
    GeoCoordinate userCoordinate,
  ) {
    final Map<String, dynamic>? tags = element['tags'] as Map<String, dynamic>?;
    final String? name = (tags?['name'] as String?)?.trim();
    if (name == null || name.isEmpty) return null;

    double? lat = (element['lat'] as num?)?.toDouble();
    double? lng = (element['lon'] as num?)?.toDouble();
    if (lat == null || lng == null) {
      final Map<String, dynamic>? center =
          element['center'] as Map<String, dynamic>?;
      lat = (center?['lat'] as num?)?.toDouble();
      lng = (center?['lon'] as num?)?.toDouble();
    }
    if (lat == null || lng == null) return null;

    final GeoCoordinate coord = GeoCoordinate(lat, lng);
    final String? category =
        (tags?['amenity'] ??
                tags?['shop'] ??
                tags?['leisure'] ??
                tags?['tourism'])
            as String?;
    final String? street = tags?['addr:street'] as String?;
    final String? houseNumber = tags?['addr:housenumber'] as String?;
    final String? suburb = tags?['addr:suburb'] as String?;
    final String? city = tags?['addr:city'] as String?;
    final List<String> addressParts = <String>[
      if (street != null && street.isNotEmpty)
        houseNumber != null && houseNumber.isNotEmpty
            ? '$street, $houseNumber'
            : street,
      if (suburb != null && suburb.isNotEmpty) suburb,
      if (city != null && city.isNotEmpty) city,
    ];

    return NearbyPlace(
      id: 'osm-${element['type']}-${element['id']}',
      name: name,
      category: category?.replaceAll('_', ' '),
      coordinate: coord,
      distanceMeters: userCoordinate.distanceTo(coord),
      address: addressParts.isEmpty ? null : addressParts.join(' · '),
    );
  }

  Future<List<NearbyPlace>> _queryNominatim(
    String query, {
    GeoCoordinate? near,
    required String language,
  }) async {
    final Map<String, String> params = <String, String>{
      'q': query,
      'format': 'jsonv2',
      'addressdetails': '1',
      'limit': '10',
      'accept-language': language,
    };
    if (near != null) {
      // Dá prioridade à região ao redor do usuário sem impedir resultados mais distantes.
      const double delta = 0.25;
      params['viewbox'] =
          '${near.longitude - delta},${near.latitude + delta},'
          '${near.longitude + delta},${near.latitude - delta}';
    }
    final Uri uri = Uri.https('nominatim.openstreetmap.org', '/search', params);
    final HttpClient client = HttpClient()..connectionTimeout = _requestTimeout;
    try {
      final HttpClientRequest request =
          await client.getUrl(uri).timeout(_requestTimeout);
      request.headers.set(HttpHeaders.userAgentHeader, _userAgent);
      final HttpClientResponse response =
          await request.close().timeout(_requestTimeout);
      if (response.statusCode != 200) return const <NearbyPlace>[];
      final String raw =
          await response.transform(utf8.decoder).join().timeout(_requestTimeout);
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) return const <NearbyPlace>[];
      final List<NearbyPlace> results = <NearbyPlace>[];
      for (final dynamic item in decoded) {
        if (item is! Map<String, dynamic>) continue;
        final double? lat = double.tryParse('${item['lat']}');
        final double? lng = double.tryParse('${item['lon']}');
        if (lat == null || lng == null) continue;
        final GeoCoordinate coord = GeoCoordinate(lat, lng);
        final String displayName = (item['display_name'] as String?) ?? '';
        final String rawName = (item['name'] as String?)?.trim() ?? '';
        final String name = rawName.isNotEmpty
            ? rawName
            : displayName.split(',').first.trim();
        if (name.isEmpty) continue;
        final String? type = item['type'] as String?;
        results.add(
          NearbyPlace(
            id: 'nom-${item['place_id']}',
            name: name,
            category: type?.replaceAll('_', ' '),
            coordinate: coord,
            distanceMeters: near?.distanceTo(coord),
            address: displayName.isNotEmpty ? displayName : null,
          ),
        );
      }
      return results;
    } on Object catch (e) {
      debugPrint('Place search failed: $e');
      return const <NearbyPlace>[];
    } finally {
      client.close(force: true);
    }
  }
}

class NoopNearbyPlacesService implements NearbyPlacesService {
  const NoopNearbyPlacesService();

  @override
  Future<List<NearbyPlace>> fetchNearby(
    GeoCoordinate coordinate, {
    double radiusMeters = 500,
    String language = 'pt',
    bool forceRefresh = false,
  }) async => const <NearbyPlace>[];

  @override
  Future<List<NearbyPlace>> searchPlaces(
    String query, {
    GeoCoordinate? near,
    String language = 'pt',
  }) async => const <NearbyPlace>[];
}

class MemoryNearbyPlacesService implements NearbyPlacesService {
  MemoryNearbyPlacesService({
    this.nearby = const <NearbyPlace>[],
    this.searchResults = const <NearbyPlace>[],
    this.failNearby = false,
  });

  List<NearbyPlace> nearby;
  List<NearbyPlace> searchResults;
  bool failNearby;

  @override
  Future<List<NearbyPlace>> fetchNearby(
    GeoCoordinate coordinate, {
    double radiusMeters = 500,
    String language = 'pt',
    bool forceRefresh = false,
  }) async {
    if (failNearby) throw StateError('Nearby places unavailable');
    return nearby;
  }

  @override
  Future<List<NearbyPlace>> searchPlaces(
    String query, {
    GeoCoordinate? near,
    String language = 'pt',
  }) async {
    final String q = query.trim().toLowerCase();
    if (q.isEmpty) return const <NearbyPlace>[];
    if (searchResults.isNotEmpty) {
      return searchResults
          .where(
            (NearbyPlace p) =>
                p.name.toLowerCase().contains(q) ||
                (p.address?.toLowerCase().contains(q) ?? false),
          )
          .toList();
    }
    return nearby
        .where(
          (NearbyPlace p) =>
              p.name.toLowerCase().contains(q) ||
              (p.address?.toLowerCase().contains(q) ?? false),
        )
        .toList();
  }
}
