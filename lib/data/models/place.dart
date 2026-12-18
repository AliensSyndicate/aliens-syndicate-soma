import '../../core/utils/geo.dart';
import '../../core/utils/map_reader.dart';

enum PlaceCategory {
  home,
  school,
  work,
  gym,
  college,
  other;

  static PlaceCategory parse(String? value) => PlaceCategory.values.firstWhere(
    (PlaceCategory c) => c.name == value,
    orElse: () => PlaceCategory.other,
  );
}

/// Janela opcional de dias da semana (1=segunda .. 7=domingo) e horários de monitoramento.
class PlaceSchedule {
  const PlaceSchedule({
    required this.daysOfWeek,
    required this.startMinute,
    required this.endMinute,
  });

  final List<int> daysOfWeek;
  final int startMinute;
  final int endMinute;

  bool isActiveAt(DateTime time) {
    if (daysOfWeek.isEmpty) return false;
    if (!daysOfWeek.contains(time.weekday)) return false;
    final int minute = time.hour * 60 + time.minute;
    if (startMinute <= endMinute) {
      return minute >= startMinute && minute <= endMinute;
    }
    // Suporta janelas noturnas que cruzam a meia-noite (ex.: 22:00–06:00).
    return minute >= startMinute || minute <= endMinute;
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
    'daysOfWeek': daysOfWeek,
    'startMinute': startMinute,
    'endMinute': endMinute,
  };

  static PlaceSchedule? fromMap(Map<String, dynamic>? map) {
    if (map == null) return null;
    final Object? rawDays = map['daysOfWeek'];
    final List<int> days = rawDays is List
        ? rawDays
              .whereType<num>()
              .map((num n) => n.toInt())
              .where((int d) => d >= 1 && d <= 7)
              .toSet()
              .toList()
        : const <int>[];
    if (days.isEmpty) return null;
    final int start = map.integer('startMinute').clamp(0, 1439);
    final int end = map.integer('endMinute', 1439).clamp(0, 1439);
    return PlaceSchedule(daysOfWeek: days, startMinute: start, endMinute: end);
  }
}

class Place {
  const Place({
    required this.id,
    required this.groupId,
    required this.name,
    required this.center,
    required this.radiusMeters,
    this.category = PlaceCategory.other,
    this.schedule,
    this.address,
    required this.createdBy,
    required this.createdAt,
    this.sharedGroupIds = const <String>[],
    this.photoUrl,
  });

  final String id;
  final String groupId;
  final String name;
  final GeoCoordinate center;
  final double radiusMeters;
  final PlaceCategory category;
  final PlaceSchedule? schedule;
  final String? address;

  /// Foto opcional do local (Storage `placePhotos/{dono}/{id}.jpg`).
  final String? photoUrl;
  final String createdBy;
  final DateTime createdAt;

  /// Grupos com os quais o dono compartilha este local (só no documento do dono;
  /// vazio = "Somente eu", o padrão). Nas cópias dentro de cada grupo fica vazio.
  final List<String> sharedGroupIds;

  bool get isPrivate => sharedGroupIds.isEmpty;

  /// Só o criador edita ou exclui (locais antigos sem criador seguem a regra legada).
  bool canBeEditedBy(String? uid) => createdBy.isEmpty || createdBy == uid;

  bool contains(GeoCoordinate point) =>
      center.distanceTo(point) <= radiusMeters;

  bool isMonitoringActiveAt(DateTime time) =>
      schedule == null || schedule!.isActiveAt(time);

  Place copyWith({
    String? name,
    GeoCoordinate? center,
    double? radiusMeters,
    PlaceCategory? category,
    PlaceSchedule? schedule,
    bool clearSchedule = false,
    String? address,
    List<String>? sharedGroupIds,
    String? groupId,
    String? photoUrl,
    bool clearPhoto = false,
  }) => Place(
    id: id,
    groupId: groupId ?? this.groupId,
    name: name ?? this.name,
    center: center ?? this.center,
    radiusMeters: radiusMeters ?? this.radiusMeters,
    category: category ?? this.category,
    schedule: clearSchedule ? null : (schedule ?? this.schedule),
    address: address ?? this.address,
    createdBy: createdBy,
    createdAt: createdAt,
    sharedGroupIds: sharedGroupIds ?? this.sharedGroupIds,
    photoUrl: clearPhoto ? null : (photoUrl ?? this.photoUrl),
  );

  Map<String, dynamic> toMap() => <String, dynamic>{
    'id': id,
    'groupId': groupId,
    'name': name,
    ...center.toMap(),
    'radius': radiusMeters,
    'category': category.name,
    if (schedule != null) 'schedule': schedule!.toMap(),
    'address': address,
    'createdBy': createdBy,
    'createdAt': createdAt.millisecondsSinceEpoch,
    'sharedGroupIds': sharedGroupIds,
    if (photoUrl != null) 'photoUrl': photoUrl,
  };

  static Place fromMap(Map<String, dynamic> map) => Place(
    id: map.str('id'),
    groupId: map.str('groupId'),
    name: map.str('name'),
    center: GeoCoordinate.fromMap(map),
    radiusMeters: map.dbl('radius', 150),
    category: PlaceCategory.parse(map.strOrNull('category')),
    schedule: PlaceSchedule.fromMap(map.mapOrNull('schedule')),
    address: map.strOrNull('address'),
    createdBy: map.str('createdBy'),
    createdAt: map.time('createdAt'),
    sharedGroupIds: map.strings('sharedGroupIds'),
    photoUrl: map.strOrNull('photoUrl'),
  );
}
