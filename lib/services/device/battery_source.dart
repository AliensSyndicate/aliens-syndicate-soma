import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/foundation.dart';

class BatteryReading {
  const BatteryReading(this.level, this.isCharging);

  final int? level;
  final bool isCharging;
}

abstract interface class BatterySource {
  Future<BatteryReading> read();
}

class DeviceBatterySource implements BatterySource {
  final Battery _battery = Battery();

  @override
  Future<BatteryReading> read() async {
    try {
      final int level = await _battery.batteryLevel;
      final BatteryState state = await _battery.batteryState;
      return BatteryReading(
        level < 0 ? null : level,
        state == BatteryState.charging || state == BatteryState.full,
      );
    } on Object catch (e) {
      debugPrint('Battery unavailable: $e');
      return const BatteryReading(null, false);
    }
  }
}

/// Fixed battery reading for tests and the self-test.
class FixedBatterySource implements BatterySource {
  FixedBatterySource(this.reading);

  BatteryReading reading;

  @override
  Future<BatteryReading> read() async => reading;
}
