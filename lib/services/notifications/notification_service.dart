import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Notification categories; each becomes an Android channel.
enum NotificationChannel { placeAlerts, safety, battery, checkIns }

abstract interface class NotificationService {
  Future<void> initialize();

  Future<bool> requestPermission();

  Future<void> show({
    required NotificationChannel channel,
    required String title,
    required String body,
  });
}

class LocalNotificationService implements NotificationService {
  LocalNotificationService({required this.channelNames});

  /// Translated channel names shown in the system settings.
  final Map<NotificationChannel, String> channelNames;
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  int _nextId = 1;

  @override
  Future<void> initialize() async {
    if (_ready) return;
    try {
      const DarwinInitializationSettings darwin = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: darwin,
          macOS: darwin,
        ),
      );
      _ready = true;
    } on Object catch (e) {
      debugPrint('Notifications unavailable: $e');
    }
  }

  @override
  Future<bool> requestPermission() async {
    await initialize();
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        return await _plugin
                .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
                ?.requestNotificationsPermission() ??
            false;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        return await _plugin
                .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
                ?.requestPermissions(alert: true, badge: true, sound: true) ??
            false;
      }
      if (defaultTargetPlatform == TargetPlatform.macOS) {
        return await _plugin
                .resolvePlatformSpecificImplementation<MacOSFlutterLocalNotificationsPlugin>()
                ?.requestPermissions(alert: true, badge: true, sound: true) ??
            false;
      }
    } on Object catch (e) {
      debugPrint('Notification permission failed: $e');
    }
    return false;
  }

  @override
  Future<void> show({
    required NotificationChannel channel,
    required String title,
    required String body,
  }) async {
    await initialize();
    if (!_ready) return;
    final String name = channelNames[channel] ?? channel.name;
    try {
      await _plugin.show(
        id: _nextId++,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channel.name,
            name,
            importance: channel == NotificationChannel.safety ? Importance.max : Importance.high,
            priority: channel == NotificationChannel.safety ? Priority.max : Priority.high,
          ),
          iOS: const DarwinNotificationDetails(),
          macOS: const DarwinNotificationDetails(),
        ),
      );
    } on Object catch (e) {
      debugPrint('Notification failed: $e');
    }
  }
}

/// Records notifications instead of showing them (tests and self-test).
class RecordingNotificationService implements NotificationService {
  final List<(NotificationChannel, String, String)> shown = <(NotificationChannel, String, String)>[];

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> show({required NotificationChannel channel, required String title, required String body}) async =>
      shown.add((channel, title, body));
}
