import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Cada categoria corresponde a um canal de notificação no Android.
enum NotificationChannel { placeAlerts, battery, checkIns, requests }

abstract interface class NotificationService {
  Future<void> initialize();

  Future<bool> requestPermission();

  /// Exibe uma notificação local. Quando [id] é informado, substitui qualquer
  /// notificação ativa com o mesmo identificador (útil para progresso → concluído).
  Future<void> show({
    required NotificationChannel channel,
    required String title,
    required String body,
    int? id,
    bool ongoing = false,
  });
}

class LocalNotificationService implements NotificationService {
  LocalNotificationService({required this.channelNames});

  final Map<NotificationChannel, String> channelNames;
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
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
          android: AndroidInitializationSettings('@drawable/ic_notification'),
          iOS: darwin,
          macOS: darwin,
        ),
      );
      // Cria os canais já na inicialização: as mensagens push (FCM) apontam
      // para eles pelo id e, sem isso, cairiam no canal genérico do sistema.
      final AndroidFlutterLocalNotificationsPlugin? android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) {
        for (final NotificationChannel c in NotificationChannel.values) {
          await android.createNotificationChannel(
            AndroidNotificationChannel(
              c.name,
              channelNames[c] ?? c.name,
              importance: Importance.high,
            ),
          );
        }
      }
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
                .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin
                >()
                ?.requestNotificationsPermission() ??
            false;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        return await _plugin
                .resolvePlatformSpecificImplementation<
                  IOSFlutterLocalNotificationsPlugin
                >()
                ?.requestPermissions(alert: true, badge: true, sound: true) ??
            false;
      }
      if (defaultTargetPlatform == TargetPlatform.macOS) {
        return await _plugin
                .resolvePlatformSpecificImplementation<
                  MacOSFlutterLocalNotificationsPlugin
                >()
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
    int? id,
    bool ongoing = false,
  }) async {
    await initialize();
    if (!_ready) return;
    final String name = channelNames[channel] ?? channel.name;
    try {
      await _plugin.show(
        id: id ?? _nextId++,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channel.name,
            name,
            importance: Importance.high,
            priority: Priority.high,
            ongoing: ongoing,
            showProgress: ongoing,
            indeterminate: ongoing,
            onlyAlertOnce: ongoing,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBanner: true,
            presentList: true,
          ),
          macOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBanner: true,
            presentList: true,
          ),
        ),
      );
    } on Object catch (e) {
      debugPrint('Notification failed: $e');
    }
  }
}

class RecordingNotificationService implements NotificationService {
  final List<(NotificationChannel, String, String)> shown =
      <(NotificationChannel, String, String)>[];
  final List<
    ({
      NotificationChannel channel,
      String title,
      String body,
      int? id,
      bool ongoing,
    })
  >
  entries =
      <
        ({
          NotificationChannel channel,
          String title,
          String body,
          int? id,
          bool ongoing,
        })
      >[];

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> show({
    required NotificationChannel channel,
    required String title,
    required String body,
    int? id,
    bool ongoing = false,
  }) async {
    shown.add((channel, title, body));
    entries.add((
      channel: channel,
      title: title,
      body: body,
      id: id,
      ongoing: ongoing,
    ));
  }
}
