import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

import '../location/location_source.dart';
import '../notifications/notification_service.dart';

/// Runtime permissions requested just-in-time on first use.
enum AppPermission { location, notifications, camera, photos }

/// Simplified runtime permission state used by the UI.
enum AppPermissionStatus {
  granted,
  denied,
  permanentlyDenied,
  serviceDisabled,
}

abstract interface class PermissionService {
  Future<AppPermissionStatus> check(AppPermission permission);

  Future<AppPermissionStatus> request(AppPermission permission);

  Future<bool> openSettings();
}

/// Real device implementation backed by [LocationSource], [NotificationService]
/// and `permission_handler`.
class DevicePermissionService implements PermissionService {
  DevicePermissionService({
    required LocationSource location,
    required NotificationService notifications,
  }) : _location = location,
       _notifications = notifications;

  final LocationSource _location;
  final NotificationService _notifications;

  @override
  Future<AppPermissionStatus> check(AppPermission permission) async {
    try {
      return switch (permission) {
        AppPermission.location => _mapLocation(await _location.checkAccess()),
        AppPermission.notifications => _mapStatus(
          await ph.Permission.notification.status,
        ),
        AppPermission.camera => _mapStatus(await ph.Permission.camera.status),
        AppPermission.photos =>
          // Android uses the system Photo Picker via image_picker without
          // declaring READ_MEDIA_IMAGES / READ_EXTERNAL_STORAGE.
          defaultTargetPlatform == TargetPlatform.android
              ? AppPermissionStatus.granted
              : _mapStatus(await ph.Permission.photos.status),
      };
    } on Object catch (e) {
      debugPrint('Permission check failed ($permission): $e');
      return AppPermissionStatus.denied;
    }
  }

  @override
  Future<AppPermissionStatus> request(AppPermission permission) async {
    try {
      switch (permission) {
        case AppPermission.location:
          return _mapLocation(await _location.requestAccess());
        case AppPermission.notifications:
          await _notifications.initialize();
          final ph.PermissionStatus status =
              await ph.Permission.notification.request();
          return _mapStatus(status);
        case AppPermission.camera:
          return _mapStatus(await ph.Permission.camera.request());
        case AppPermission.photos:
          if (defaultTargetPlatform == TargetPlatform.android) {
            return AppPermissionStatus.granted;
          }
          return _mapStatus(await ph.Permission.photos.request());
      }
    } on Object catch (e) {
      debugPrint('Permission request failed ($permission): $e');
      return AppPermissionStatus.denied;
    }
  }

  @override
  Future<bool> openSettings() async {
    try {
      return await ph.openAppSettings();
    } on Object catch (e) {
      debugPrint('Open app settings failed: $e');
      return false;
    }
  }

  AppPermissionStatus _mapLocation(LocationAccess access) => switch (access) {
    LocationAccess.always ||
    LocationAccess.whileInUse => AppPermissionStatus.granted,
    LocationAccess.denied => AppPermissionStatus.denied,
    LocationAccess.deniedForever => AppPermissionStatus.permanentlyDenied,
    LocationAccess.serviceDisabled => AppPermissionStatus.serviceDisabled,
  };

  AppPermissionStatus _mapStatus(ph.PermissionStatus status) {
    if (status.isGranted || status.isLimited || status.isProvisional) {
      return AppPermissionStatus.granted;
    }
    if (status.isPermanentlyDenied || status.isRestricted) {
      return AppPermissionStatus.permanentlyDenied;
    }
    return AppPermissionStatus.denied;
  }
}

/// In-memory implementation for tests and self-test runs.
class MemoryPermissionService implements PermissionService {
  MemoryPermissionService({
    Map<AppPermission, AppPermissionStatus>? initial,
    this.grantOnRequest = true,
  }) : _statuses = Map<AppPermission, AppPermissionStatus>.of(
         initial ?? const <AppPermission, AppPermissionStatus>{},
       );

  final Map<AppPermission, AppPermissionStatus> _statuses;
  bool grantOnRequest;

  final List<AppPermission> requested = <AppPermission>[];
  int openSettingsCalls = 0;

  void setStatus(AppPermission permission, AppPermissionStatus status) {
    _statuses[permission] = status;
  }

  @override
  Future<AppPermissionStatus> check(AppPermission permission) async =>
      _statuses[permission] ?? AppPermissionStatus.granted;

  @override
  Future<AppPermissionStatus> request(AppPermission permission) async {
    requested.add(permission);
    final AppPermissionStatus current = await check(permission);
    if (current == AppPermissionStatus.granted) return current;
    final AppPermissionStatus next = grantOnRequest
        ? AppPermissionStatus.granted
        : AppPermissionStatus.permanentlyDenied;
    _statuses[permission] = next;
    return next;
  }

  @override
  Future<bool> openSettings() async {
    openSettingsCalls++;
    return true;
  }
}
