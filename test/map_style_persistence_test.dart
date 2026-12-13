import 'dart:io';

import 'package:bruci/data/local/adapters/app_settings_adapter.dart';
import 'package:bruci/data/local/hive_schema.dart';
import 'package:bruci/data/models/app_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  test('the chosen map layer is still there after the app is closed and reopened', () async {
    final Directory dir = await Directory.systemTemp.createTemp('bruci_settings');
    Hive.init(dir.path);
    Hive.registerAdapter(AppSettingsAdapter());
    Box<AppSettings> box = await Hive.openBox<AppSettings>(HiveSchema.settingsBox);
    await box.put(HiveSchema.settingsKey, const AppSettings().copyWith(mapStyle: MapStyle.satellite));
    await Hive.close();

    box = await Hive.openBox<AppSettings>(HiveSchema.settingsBox);
    expect(box.get(HiveSchema.settingsKey)!.mapStyle, MapStyle.satellite);
    await Hive.close();
    await dir.delete(recursive: true);
  });
}
