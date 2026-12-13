import 'package:hive/hive.dart';

import '../models/app_settings.dart';
import '../repositories/settings_repository.dart';
import 'hive_schema.dart';

class HiveSettingsRepository implements SettingsRepository {
  HiveSettingsRepository() : _box = Hive.box<AppSettings>(HiveSchema.settingsBox);

  final Box<AppSettings> _box;

  @override
  AppSettings load() => _box.get(HiveSchema.settingsKey) ?? const AppSettings();

  @override
  Future<void> save(AppSettings settings) => _box.put(HiveSchema.settingsKey, settings);
}
