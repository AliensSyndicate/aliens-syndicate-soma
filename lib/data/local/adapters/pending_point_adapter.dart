import 'package:hive/hive.dart';

import '../../../core/utils/geo.dart';
import '../../models/location_point.dart';
import '../../repositories/pending_sync_repository.dart';
import '../hive_schema.dart';

class PendingPointAdapter extends TypeAdapter<PendingPoint> {
  @override
  final int typeId = HiveSchema.pendingPointTypeId;

  @override
  PendingPoint read(BinaryReader reader) {
    final String groupId = reader.readString();
    final String uid = reader.readString();
    final String id = reader.readString();
    final double lat = reader.readDouble();
    final double lng = reader.readDouble();
    final double accuracy = reader.readDouble();
    final double speed = reader.readDouble();
    final int timestamp = reader.readInt();
    final int battery = reader.readInt();
    return PendingPoint(
      groupId: groupId,
      uid: uid,
      point: LocationPoint(
        id: id,
        coordinate: GeoCoordinate(lat, lng),
        accuracyMeters: accuracy,
        speedMps: speed,
        timestamp: DateTime.fromMillisecondsSinceEpoch(timestamp),
        batteryLevel: battery < 0 ? null : battery,
      ),
    );
  }

  @override
  void write(BinaryWriter writer, PendingPoint obj) {
    writer
      ..writeString(obj.groupId)
      ..writeString(obj.uid)
      ..writeString(obj.point.id)
      ..writeDouble(obj.point.coordinate.latitude)
      ..writeDouble(obj.point.coordinate.longitude)
      ..writeDouble(obj.point.accuracyMeters)
      ..writeDouble(obj.point.speedMps)
      ..writeInt(obj.point.timestamp.millisecondsSinceEpoch)
      ..writeInt(obj.point.batteryLevel ?? -1);
  }
}
