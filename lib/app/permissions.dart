import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../design/ui.dart';

enum AppPermission { notifications, camera }

enum PermissionStatus { granted, denied, permanentlyDenied }

abstract class PermissionGateway {
  Future<PermissionStatus> status(AppPermission permission);
  Future<PermissionStatus> request(AppPermission permission);
  Future<bool> openSettings();
}

class DevicePermissions implements PermissionGateway {
  static const _channel = MethodChannel('soma/permissions');
  const DevicePermissions();

  static bool get _supported =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  static PermissionStatus _parse(String? raw) => switch (raw) {
    null || 'granted' => PermissionStatus.granted,
    'permanentlyDenied' => PermissionStatus.permanentlyDenied,
    _ => PermissionStatus.denied,
  };

  Future<PermissionStatus> _fallbackNotificationStatus() async {
    final plugin = FlutterLocalNotificationsPlugin();
    if (Platform.isAndroid) {
      final android = plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final enabled = await android?.areNotificationsEnabled();
      return enabled == true
          ? PermissionStatus.granted
          : PermissionStatus.denied;
    }
    if (Platform.isIOS) {
      final ios = plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      final options = await ios?.checkPermissions();
      return options?.isEnabled == true
          ? PermissionStatus.granted
          : PermissionStatus.denied;
    }
    return PermissionStatus.granted;
  }

  Future<PermissionStatus> _fallbackNotificationRequest() async {
    final plugin = FlutterLocalNotificationsPlugin();
    if (Platform.isAndroid) {
      final android = plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final granted = await android?.requestNotificationsPermission();
      return granted == true
          ? PermissionStatus.granted
          : PermissionStatus.denied;
    }
    if (Platform.isIOS) {
      final ios = plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      final granted = await ios?.requestPermissions(alert: true, sound: true);
      return granted == true
          ? PermissionStatus.granted
          : PermissionStatus.permanentlyDenied;
    }
    return PermissionStatus.granted;
  }

  @override
  Future<PermissionStatus> status(AppPermission permission) async {
    if (!_supported) return PermissionStatus.granted;
    try {
      final result = await _channel.invokeMethod<String>('status', {
        'permission': permission.name,
      });
      return _parse(result);
    } on MissingPluginException {
      if (permission == AppPermission.notifications) {
        return _fallbackNotificationStatus();
      }
      return PermissionStatus.denied;
    }
  }

  @override
  Future<PermissionStatus> request(AppPermission permission) async {
    if (!_supported) return PermissionStatus.granted;
    try {
      final result = await _channel.invokeMethod<String>('request', {
        'permission': permission.name,
      });
      return _parse(result);
    } on MissingPluginException {
      if (permission == AppPermission.notifications) {
        return _fallbackNotificationRequest();
      }
      return PermissionStatus.granted;
    }
  }

  @override
  Future<bool> openSettings() async {
    if (!_supported) return false;
    try {
      return await _channel.invokeMethod<bool>('openSettings') ?? false;
    } on MissingPluginException {
      return false;
    }
  }
}

typedef _PermissionCopy = ({
  Glyph glyph,
  String title,
  String body,
  String blocked,
});

abstract final class AppPermissions {
  static PermissionGateway gateway = const DevicePermissions();

  static _PermissionCopy _copy(AppPermission permission) =>
      switch (permission) {
        AppPermission.notifications => (
          glyph: Symbols.bell,
          title: S.permissionNotificationsTitle,
          body: S.permissionNotificationsBody,
          blocked: S.permissionNotificationsBlocked,
        ),
        AppPermission.camera => (
          glyph: Symbols.camera,
          title: S.permissionCameraTitle,
          body: S.permissionCameraBody,
          blocked: S.permissionCameraBlocked,
        ),
      };

  /// Garante que [permission] esteja concedida antes de usar o recurso.
  /// Se ainda não foi concedida, exibe o modal sheet genérico explicando
  /// o motivo e só então dispara a solicitação do sistema (ou abre as
  /// configurações quando bloqueada permanentemente).
  static Future<bool> ensure(
    BuildContext context,
    AppPermission permission, {
    String? reason,
  }) async {
    final current = await gateway.status(permission);
    if (current == PermissionStatus.granted) return true;
    if (!context.mounted) return false;

    final copy = _copy(permission);
    final blocked = current == PermissionStatus.permanentlyDenied;
    final proceed = await permissionSheet(
      context,
      glyph: copy.glyph,
      title: copy.title,
      description: blocked ? copy.blocked : (reason ?? copy.body),
      actionLabel: blocked ? S.openSettings : S.allow,
    );
    if (!proceed || !context.mounted) return false;

    if (blocked) {
      await gateway.openSettings();
      return false;
    }

    final result = await gateway.request(permission);
    return result == PermissionStatus.granted;
  }
}
