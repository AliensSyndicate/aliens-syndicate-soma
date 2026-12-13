import 'package:hive/hive.dart';

import '../../models/app_settings.dart';
import '../hive_schema.dart';

/// Hand-written adapter (no code generation). Field numbers are stable; new
/// fields get new numbers and old readers ignore unknown ones.
class AppSettingsAdapter extends TypeAdapter<AppSettings> {
  @override
  final int typeId = HiveSchema.appSettingsTypeId;

  @override
  AppSettings read(BinaryReader reader) {
    final int count = reader.readByte();
    final Map<int, dynamic> f = <int, dynamic>{
      for (int i = 0; i < count; i++) reader.readByte(): reader.read(),
    };
    return AppSettings(
      distanceUnit: DistanceUnit.values[(f[0] as int?) ?? 0],
      mapStyle: MapStyle.values[(f[1] as int?) ?? 0],
      driveDetectionEnabled: (f[2] as bool?) ?? true,
      lowBatteryAlertsEnabled: (f[3] as bool?) ?? true,
      checkInNotificationsEnabled: (f[4] as bool?) ?? true,
      sosNotificationsEnabled: (f[5] as bool?) ?? true,
      permissionsPrimerSeen: (f[6] as bool?) ?? false,
      lastSeenCircleId: f[7] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, AppSettings obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.distanceUnit.index)
      ..writeByte(1)
      ..write(obj.mapStyle.index)
      ..writeByte(2)
      ..write(obj.driveDetectionEnabled)
      ..writeByte(3)
      ..write(obj.lowBatteryAlertsEnabled)
      ..writeByte(4)
      ..write(obj.checkInNotificationsEnabled)
      ..writeByte(5)
      ..write(obj.sosNotificationsEnabled)
      ..writeByte(6)
      ..write(obj.permissionsPrimerSeen)
      ..writeByte(7)
      ..write(obj.lastSeenCircleId);
  }
}
