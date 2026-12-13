import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/utils/geo.dart';
import 'location_source.dart';

/// Real device location through the geolocator plugin.
///
/// Android: runs as a foreground service with a persistent notification so
/// updates continue in the background. iOS: background location updates with
/// automatic pausing disabled.
class GeolocatorLocationSource implements LocationSource {
  GeolocatorLocationSource({
    required this.backgroundNotificationTitle,
    required this.backgroundNotificationText,
  });

  final String backgroundNotificationTitle;
  final String backgroundNotificationText;

  /// Minimum movement between updates (estimated, see MECHANICS.md).
  static const int distanceFilterMeters = 25;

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
      // A second request upgrades "while in use" to "always" where the OS
      // allows asking again.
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
  Stream<LocationFix> fixes() => Geolocator.getPositionStream(locationSettings: _settings()).map(_toFix);

  @override
  Future<void> openSettings() async {
    await Geolocator.openAppSettings();
  }

  LocationSettings _settings() {
    if (kIsWeb) return const LocationSettings(distanceFilter: distanceFilterMeters);
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return AndroidSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: distanceFilterMeters,
          intervalDuration: const Duration(seconds: 30),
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
          accuracy: LocationAccuracy.high,
          distanceFilter: distanceFilterMeters,
          activityType: ActivityType.otherNavigation,
          pauseLocationUpdatesAutomatically: false,
          showBackgroundLocationIndicator: false,
          allowBackgroundLocationUpdates: defaultTargetPlatform == TargetPlatform.iOS,
        );
      default:
        return const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: distanceFilterMeters);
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
