import 'package:hive/hive.dart';

import '../../models/app_settings.dart';
import '../hive_schema.dart';

/// Os números de campo são estáveis para compatibilidade binária: novos campos
/// recebem novos números e leitores antigos ignoram desconhecidos. Os números 2
/// (detecção de direção) e 5 (notificações SOS) foram removidos e não devem ser
/// reutilizados.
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
      lowBatteryAlertsEnabled: (f[3] as bool?) ?? true,
      checkInNotificationsEnabled: (f[4] as bool?) ?? true,
      permissionsPrimerSeen: (f[6] as bool?) ?? false,
      lastSeenCircleId: f[7] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, AppSettings obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.distanceUnit.index)
      ..writeByte(1)
      ..write(obj.mapStyle.index)
      ..writeByte(3)
      ..write(obj.lowBatteryAlertsEnabled)
      ..writeByte(4)
      ..write(obj.checkInNotificationsEnabled)
      ..writeByte(6)
      ..write(obj.permissionsPrimerSeen)
      ..writeByte(7)
      ..write(obj.lastSeenCircleId);
  }
}
