import '../models/app_settings.dart';

/// Device-local preferences.
abstract interface class SettingsRepository {
  AppSettings load();

  Future<void> save(AppSettings settings);
}
