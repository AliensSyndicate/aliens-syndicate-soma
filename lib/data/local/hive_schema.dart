abstract final class HiveSchema {
  /// Incremente ao alterar um layout salvo; [HiveBootstrap] migra ou limpa o cache.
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
