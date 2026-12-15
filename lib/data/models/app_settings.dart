enum DistanceUnit { automatic, imperial, metric }

enum MapStyle { standard, satellite }

class AppSettings {
  const AppSettings({
    this.distanceUnit = DistanceUnit.automatic,
    this.mapStyle = MapStyle.standard,
    this.lowBatteryAlertsEnabled = true,
    this.checkInNotificationsEnabled = true,
    this.permissionsPrimerSeen = false,
    this.lastSeenCircleId,
  });

  /// Incrementado sempre que o layout salvo no adapter do Hive mudar.
  static const int schemaVersion = 1;

  final DistanceUnit distanceUnit;
  final MapStyle mapStyle;
  final bool lowBatteryAlertsEnabled;
  final bool checkInNotificationsEnabled;
  final bool permissionsPrimerSeen;
  final String? lastSeenCircleId;

  AppSettings copyWith({
    DistanceUnit? distanceUnit,
    MapStyle? mapStyle,
    bool? lowBatteryAlertsEnabled,
    bool? checkInNotificationsEnabled,
    bool? permissionsPrimerSeen,
    String? lastSeenCircleId,
  }) => AppSettings(
    distanceUnit: distanceUnit ?? this.distanceUnit,
    mapStyle: mapStyle ?? this.mapStyle,
    lowBatteryAlertsEnabled:
        lowBatteryAlertsEnabled ?? this.lowBatteryAlertsEnabled,
    checkInNotificationsEnabled:
        checkInNotificationsEnabled ?? this.checkInNotificationsEnabled,
    permissionsPrimerSeen: permissionsPrimerSeen ?? this.permissionsPrimerSeen,
    lastSeenCircleId: lastSeenCircleId ?? this.lastSeenCircleId,
  );
}
