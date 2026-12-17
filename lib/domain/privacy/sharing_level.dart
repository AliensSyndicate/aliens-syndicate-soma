import 'dart:math' as math;

import '../../core/utils/geo.dart';
import '../../data/models/member_location.dart';

/// O que uma conexão enxerga da sua localização.
enum SharingLevel {
  exact,
  approximate,
  none;

  static SharingLevel parse(String? value) => SharingLevel.values.firstWhere(
    (SharingLevel l) => l.name == value,
    orElse: () => SharingLevel.exact,
  );
}

/// Gera a localização aproximada: a coordenada vira o centro de uma célula de
/// grade e o resto que identifica o lugar (endereço, lugar salvo, direção,
/// velocidade) é removido. O mesmo ponto real sempre cai na mesma célula, então
/// observar vários envios não afina a posição.
abstract final class LocationObfuscator {
  /// Lado da célula, em metros (configurável; não validado em campo).
  static const double defaultCellMeters = 1000;

  static GeoCoordinate snap(
    GeoCoordinate c, {
    double cellMeters = defaultCellMeters,
  }) {
    const double metersPerDegree = 111320;
    final double latStep = cellMeters / metersPerDegree;
    final double lat =
        (c.latitude / latStep).floorToDouble() * latStep + latStep / 2;
    // O passo da longitude usa a latitude do CENTRO da linha, não a do ponto:
    // assim todos os pontos da mesma célula dão exatamente o mesmo resultado.
    final double cosLat = math.max(0.01, math.cos(lat * math.pi / 180));
    final double lngStep = cellMeters / (metersPerDegree * cosLat);
    final double lng =
        (c.longitude / lngStep).floorToDouble() * lngStep + lngStep / 2;
    return GeoCoordinate(lat, lng);
  }

  static MemberLocation approximate(
    MemberLocation l, {
    double cellMeters = defaultCellMeters,
  }) => MemberLocation(
    coordinate: snap(l.coordinate, cellMeters: cellMeters),
    accuracyMeters: math.max(l.accuracyMeters, cellMeters / 2),
    speedMps: 0,
    timestamp: l.timestamp,
    since: l.timestamp,
    batteryLevel: l.batteryLevel,
    isCharging: l.isCharging,
  );
}

/// Compartilhamento temporário: liga a localização nos [groupIds] até [until] e
/// depois restaura [previous] (estado de cada grupo antes de começar).
class TemporarySharing {
  const TemporarySharing({
    required this.groupIds,
    required this.until,
    required this.previous,
  });

  final List<String> groupIds;
  final DateTime until;
  final Map<String, bool> previous;

  bool isExpiredAt(DateTime now) => !now.isBefore(until);

  Map<String, dynamic> toMap() => <String, dynamic>{
    'groupIds': groupIds,
    'until': until.millisecondsSinceEpoch,
    'previous': previous,
  };

  static TemporarySharing? fromMap(Map<String, dynamic>? m) {
    if (m == null) return null;
    final Object? until = m['until'];
    if (until is! num) return null;
    final Object? prev = m['previous'];
    return TemporarySharing(
      groupIds: <String>[
        for (final Object? g
            in (m['groupIds'] as List<dynamic>? ?? const <dynamic>[]))
          if (g is String) g,
      ],
      until: DateTime.fromMillisecondsSinceEpoch(until.toInt()),
      previous: prev is Map
          ? <String, bool>{
              for (final MapEntry<dynamic, dynamic> e in prev.entries)
                if (e.key is String && e.value is bool)
                  e.key as String: e.value as bool,
            }
          : const <String, bool>{},
    );
  }
}

/// Preferências de privacidade da pessoa. Uma restrição explícita por conexão
/// vence qualquer permissão de grupo: [levelFor] é a palavra final.
class SharingPrefs {
  const SharingPrefs({
    this.defaultLevel = SharingLevel.exact,
    this.levels = const <String, SharingLevel>{},
    this.temporary,
  });

  /// Para quem não tem regra própria (ex.: quem entrou por link, sem conexão).
  final SharingLevel defaultLevel;
  final Map<String, SharingLevel> levels;
  final TemporarySharing? temporary;

  SharingLevel levelFor(String viewerUid) => levels[viewerUid] ?? defaultLevel;

  SharingPrefs withLevel(String viewerUid, SharingLevel level) => SharingPrefs(
    defaultLevel: defaultLevel,
    levels: <String, SharingLevel>{...levels, viewerUid: level},
    temporary: temporary,
  );

  SharingPrefs withTemporary(TemporarySharing? t) =>
      SharingPrefs(defaultLevel: defaultLevel, levels: levels, temporary: t);

  Map<String, dynamic> toMap() => <String, dynamic>{
    'defaultLevel': defaultLevel.name,
    'levels': <String, String>{
      for (final MapEntry<String, SharingLevel> e in levels.entries)
        e.key: e.value.name,
    },
    'temporary': temporary?.toMap(),
  };

  static SharingPrefs fromMap(Map<String, dynamic>? m) {
    if (m == null) return const SharingPrefs();
    final Object? raw = m['levels'];
    return SharingPrefs(
      defaultLevel: SharingLevel.parse(m['defaultLevel'] as String?),
      levels: raw is Map
          ? <String, SharingLevel>{
              for (final MapEntry<dynamic, dynamic> e in raw.entries)
                if (e.key is String)
                  e.key as String: SharingLevel.parse(e.value as String?),
            }
          : const <String, SharingLevel>{},
      temporary: TemporarySharing.fromMap(
        m['temporary'] as Map<String, dynamic>?,
      ),
    );
  }
}
