import '../../core/utils/map_reader.dart';

/// Agenda recorrente de compartilhamento (Plus), por grupo: a localização só é
/// compartilhada nos [days] da semana entre [startMinutes] e [endMinutes]
/// (minutos desde a meia-noite). Se o fim for menor que o início, a janela
/// atravessa a meia-noite e termina no dia seguinte.
class SharingSchedule {
  const SharingSchedule({
    required this.groupId,
    required this.days,
    required this.startMinutes,
    required this.endMinutes,
    this.enabled = true,
  });

  final String groupId;

  /// Dias da semana como em [DateTime.weekday]: 1 = segunda ... 7 = domingo.
  final Set<int> days;
  final int startMinutes;
  final int endMinutes;
  final bool enabled;

  bool get overnight => endMinutes <= startMinutes;

  /// A agenda está "aberta" (compartilhando) em [t]?
  bool isOpenAt(DateTime t) {
    if (!enabled || days.isEmpty) return false;
    final int now = t.hour * 60 + t.minute;
    if (!overnight) {
      return days.contains(t.weekday) && now >= startMinutes && now < endMinutes;
    }
    // Janela que atravessa a meia-noite: a parte da noite conta no dia de
    // início, a da madrugada no dia seguinte ao início.
    if (now >= startMinutes) return days.contains(t.weekday);
    if (now < endMinutes) {
      final int previous = t.weekday == 1 ? 7 : t.weekday - 1;
      return days.contains(previous);
    }
    return false;
  }

  SharingSchedule copyWith({
    Set<int>? days,
    int? startMinutes,
    int? endMinutes,
    bool? enabled,
  }) => SharingSchedule(
    groupId: groupId,
    days: days ?? this.days,
    startMinutes: startMinutes ?? this.startMinutes,
    endMinutes: endMinutes ?? this.endMinutes,
    enabled: enabled ?? this.enabled,
  );

  Map<String, dynamic> toMap() => <String, dynamic>{
    'groupId': groupId,
    'days': days.toList()..sort(),
    'start': startMinutes,
    'end': endMinutes,
    'enabled': enabled,
  };

  static SharingSchedule? fromMap(Map<String, dynamic>? m) {
    if (m == null) return null;
    final String groupId = m.str('groupId');
    if (groupId.isEmpty) return null;
    final Object? rawDays = m['days'];
    return SharingSchedule(
      groupId: groupId,
      days: <int>{
        if (rawDays is List)
          for (final Object? d in rawDays)
            if (d is num && d >= 1 && d <= 7) d.toInt(),
      },
      startMinutes: (m.intOrNull('start') ?? 0).clamp(0, 1439),
      endMinutes: (m.intOrNull('end') ?? 0).clamp(0, 1439),
      enabled: m['enabled'] != false,
    );
  }
}
