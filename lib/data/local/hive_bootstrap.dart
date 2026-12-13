import 'package:hive_flutter/hive_flutter.dart';

import '../models/app_settings.dart';
import '../repositories/pending_sync_repository.dart';
import 'adapters/app_settings_adapter.dart';
import 'adapters/pending_point_adapter.dart';
import 'hive_schema.dart';

/// Opens the local boxes and applies data-version migrations.
abstract final class HiveBootstrap {
  static Future<void> initialize() async {
    await Hive.initFlutter('bruci');
    if (!Hive.isAdapterRegistered(HiveSchema.appSettingsTypeId)) {
      Hive.registerAdapter(AppSettingsAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveSchema.pendingPointTypeId)) {
      Hive.registerAdapter(PendingPointAdapter());
    }
    final Box<dynamic> meta = await Hive.openBox<dynamic>(HiveSchema.metaBox);
    final int stored = (meta.get(HiveSchema.versionKey) as int?) ?? 0;
    if (stored != HiveSchema.dataVersion) {
      await _migrate(from: stored);
      await meta.put(HiveSchema.versionKey, HiveSchema.dataVersion);
    }
    await Hive.openBox<AppSettings>(HiveSchema.settingsBox);
    await Hive.openBox<PendingPoint>(HiveSchema.pendingBox);
    await Hive.openBox<dynamic>(HiveSchema.cacheBox);
  }

  static Future<void> _migrate({required int from}) async {
    // Version 0 -> 1: first release, nothing to convert. Future versions add
    // conversion steps here; unknown layouts of the cache are discarded.
    if (from != 0) await Hive.deleteBoxFromDisk(HiveSchema.cacheBox);
  }
}
