import 'dart:async';

import 'location_source.dart';

/// Fonte de localização para testes e `--self-test`; nunca alimenta o mapa real.
class ScriptedLocationSource implements LocationSource {
  final StreamController<LocationFix> _controller = StreamController<LocationFix>.broadcast();
  LocationFix? _last;
  LocationAccess access = LocationAccess.always;
  LocationTrackingMode activeMode = LocationTrackingMode.standard;
  int streamStarts = 0;

  void emit(LocationFix fix) {
    _last = fix;
    _controller.add(fix);
  }

  @override
  Future<LocationAccess> checkAccess() async => access;

  @override
  Future<LocationAccess> requestAccess() async => access;

  @override
  Future<LocationFix?> currentFix() async => _last;

  @override
  Stream<LocationFix> fixes({LocationTrackingMode mode = LocationTrackingMode.standard}) {
    activeMode = mode;
    streamStarts++;
    return _controller.stream;
  }

  @override
  Future<void> openSettings() async {}
}
