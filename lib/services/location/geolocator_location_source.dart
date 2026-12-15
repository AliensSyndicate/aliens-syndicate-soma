import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/utils/geo.dart';
import 'location_source.dart';

/// Android: executa como foreground service com notificação persistente.
/// iOS: atualizações em segundo plano com pausa automática desativada.
class GeolocatorLocationSource implements LocationSource {
  GeolocatorLocationSource({
    required this.backgroundNotificationTitle,
    required this.backgroundNotificationText,
  });

  final String backgroundNotificationTitle;
  final String backgroundNotificationText;

  static const int distanceFilterMeters = 25;

  static const int liveDistanceFilterMeters = 5;

  static const Duration standardInterval = Duration(seconds: 30);
  static const Duration liveInterval = Duration(seconds: 2);

  @override
  Future<LocationAccess> checkAccess() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return LocationAccess.serviceDisabled;
      return _map(await Geolocator.checkPermission());
    } on Object catch (e) {
      debugPrint('Location access check failed: $e');
      return LocationAccess.denied;
    }
  }

  @override
  Future<LocationAccess> requestAccess() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return LocationAccess.serviceDisabled;
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      // Segunda solicitação promove "enquanto estiver em uso" para "sempre"
      // onde o SO permite perguntar novamente.
      if (permission == LocationPermission.whileInUse) {
        permission = await Geolocator.requestPermission();
      }
      return _map(permission);
    } on Object catch (e) {
      debugPrint('Location permission request failed: $e');
      return LocationAccess.denied;
    }
  }

  @override
  Future<LocationFix?> currentFix() async {
    try {
      final Position p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      return _toFix(p);
    } on Object catch (e) {
      debugPrint('Current position unavailable: $e');
      return null;
    }
  }

  @override
  Stream<LocationFix> fixes({LocationTrackingMode mode = LocationTrackingMode.standard}) =>
      Geolocator.getPositionStream(locationSettings: _settings(mode)).map(_toFix);

  @override
  Future<void> openSettings() async {
    await Geolocator.openAppSettings();
  }

  LocationSettings _settings(LocationTrackingMode mode) {
    final bool live = mode == LocationTrackingMode.live;
    final int filter = live ? liveDistanceFilterMeters : distanceFilterMeters;
    final LocationAccuracy accuracy =
        live ? LocationAccuracy.bestForNavigation : LocationAccuracy.high;
    if (kIsWeb) return LocationSettings(accuracy: accuracy, distanceFilter: filter);
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return AndroidSettings(
          accuracy: accuracy,
          distanceFilter: filter,
          intervalDuration: live ? liveInterval : standardInterval,
          foregroundNotificationConfig: ForegroundNotificationConfig(
            notificationTitle: backgroundNotificationTitle,
            notificationText: backgroundNotificationText,
            notificationIcon: const AndroidResource(name: 'ic_notification', defType: 'drawable'),
            enableWakeLock: true,
            setOngoing: true,
          ),
        );
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
        return AppleSettings(
          accuracy: accuracy,
          distanceFilter: filter,
          activityType: live ? ActivityType.automotiveNavigation : ActivityType.otherNavigation,
          pauseLocationUpdatesAutomatically: false,
          showBackgroundLocationIndicator: false,
          allowBackgroundLocationUpdates: defaultTargetPlatform == TargetPlatform.iOS,
        );
      default:
        return LocationSettings(accuracy: accuracy, distanceFilter: filter);
    }
  }

  LocationFix _toFix(Position p) => LocationFix(
        coordinate: GeoCoordinate(p.latitude, p.longitude),
        accuracyMeters: p.accuracy,
        speedMps: p.speed < 0 ? 0 : p.speed,
        headingDegrees: p.heading,
        timestamp: p.timestamp,
      );

  LocationAccess _map(LocationPermission p) => switch (p) {
        LocationPermission.always => LocationAccess.always,
        LocationPermission.whileInUse => LocationAccess.whileInUse,
        LocationPermission.deniedForever => LocationAccess.deniedForever,
        LocationPermission.denied || LocationPermission.unableToDetermine => LocationAccess.denied,
      };
}
