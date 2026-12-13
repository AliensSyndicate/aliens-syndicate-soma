/// Distance unit preference. [automatic] follows the device region.
enum DistanceUnit { automatic, imperial, metric }

/// Map imagery style.
enum MapStyle { standard, satellite }

/// Preferences stored on this device only (Hive).
class AppSettings {
  const AppSettings({
    this.distanceUnit = DistanceUnit.automatic,
    this.mapStyle = MapStyle.standard,
    this.driveDetectionEnabled = true,
    this.lowBatteryAlertsEnabled = true,
    this.checkInNotificationsEnabled = true,
    this.sosNotificationsEnabled = true,
    this.permissionsPrimerSeen = false,
    this.lastSeenCircleId,
  });

  /// Bumped whenever the stored layout changes; see the Hive adapter.
  static const int schemaVersion = 1;

  final DistanceUnit distanceUnit;
  final MapStyle mapStyle;
  final bool driveDetectionEnabled;
  final bool lowBatteryAlertsEnabled;
  final bool checkInNotificationsEnabled;
  final bool sosNotificationsEnabled;
  final bool permissionsPrimerSeen;
  final String? lastSeenCircleId;

  AppSettings copyWith({
    DistanceUnit? distanceUnit,
    MapStyle? mapStyle,
    bool? driveDetectionEnabled,
    bool? lowBatteryAlertsEnabled,
    bool? checkInNotificationsEnabled,
    bool? sosNotificationsEnabled,
    bool? permissionsPrimerSeen,
    String? lastSeenCircleId,
  }) =>
      AppSettings(
        distanceUnit: distanceUnit ?? this.distanceUnit,
        mapStyle: mapStyle ?? this.mapStyle,
        driveDetectionEnabled: driveDetectionEnabled ?? this.driveDetectionEnabled,
        lowBatteryAlertsEnabled: lowBatteryAlertsEnabled ?? this.lowBatteryAlertsEnabled,
        checkInNotificationsEnabled:
            checkInNotificationsEnabled ?? this.checkInNotificationsEnabled,
        sosNotificationsEnabled: sosNotificationsEnabled ?? this.sosNotificationsEnabled,
        permissionsPrimerSeen: permissionsPrimerSeen ?? this.permissionsPrimerSeen,
        lastSeenCircleId: lastSeenCircleId ?? this.lastSeenCircleId,
      );
}
