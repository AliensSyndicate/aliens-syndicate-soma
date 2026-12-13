import 'package:flutter/foundation.dart';

import '../../data/models/app_settings.dart';
import '../../data/repositories/settings_repository.dart';

class SettingsController extends ChangeNotifier {
  SettingsController(this._repository) : _settings = _repository.load();

  final SettingsRepository _repository;
  AppSettings _settings;

  AppSettings get value => _settings;

  Future<void> update(AppSettings Function(AppSettings current) change) async {
    _settings = change(_settings);
    notifyListeners();
    await _repository.save(_settings);
  }
}
