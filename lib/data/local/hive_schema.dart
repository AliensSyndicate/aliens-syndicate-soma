/// Hive box names, type ids and data version.
abstract final class HiveSchema {
  /// Bump when a stored layout changes; [HiveBootstrap] migrates or clears.
  static const int dataVersion = 1;

  static const String metaBox = 'meta';
  static const String settingsBox = 'settings';
  static const String pendingBox = 'pending_points';
  static const String cacheBox = 'cache';

  static const String versionKey = 'dataVersion';
  static const String settingsKey = 'current';

  static const int appSettingsTypeId = 1;
  static const int pendingPointTypeId = 2;
}
