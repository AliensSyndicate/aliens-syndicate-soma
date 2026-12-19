import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../design/tokens/strings.dart';
import '../finance/domain/ledger.dart';
import '../finance/domain/dates.dart';

class Reminders {
  final action = ValueNotifier<NotificationResponse?>(null);
  final plugin = FlutterLocalNotificationsPlugin();
  Future<void> init() async {
    await plugin.initialize(
      onDidReceiveNotificationResponse: (r) => action.value = r,
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_reminder'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    final launch = await plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true) {
      action.value = launch?.notificationResponse;
    }
  }

  Future<bool> request() async {
    final android = plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final ios = plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    return await android?.requestNotificationsPermission() ??
        await ios?.requestPermissions(alert: true, sound: true) ??
        false;
  }

  Future<void> _queue = Future.value();
  Future<void> schedule(
    Ledger book, [
    Map<String, DateTime> postponed = const {},
  ]) {
    final task = _queue.then((_) => _schedule(book, postponed));
    _queue = task.catchError((Object _) {});
    return task;
  }

  Future<void> _schedule(Ledger book, Map<String, DateTime> postponed) async {
    final now = DateTime.now();
    final pending = <(DateTime, String)>[];
    for (final o in book.range(addDays(now, -1), addMonths(now, 14))) {
      final offset = o.bill.reminder;
      if (offset == null || o.remaining == 0) continue;
      final d = o.bill.due;
      final when =
          postponed[o.id] ?? DateTime(d.year, d.month, d.day, 0, offset);
      if (when.isAfter(now)) pending.add((when, o.id));
    }
    pending.sort((a, b) => a.$1.compareTo(b.$1));
    await plugin.cancelAllPendingNotifications();
    for (final entry in pending.take(60).indexed) {
      await plugin.zonedSchedule(
        id: entry.$1,
        title: S.title,
        body: S.notice,
        payload: entry.$2.$2,
        scheduledDate: tz.TZDateTime.from(entry.$2.$1, tz.UTC),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'due',
            S.channel,
            actions: [
              AndroidNotificationAction(
                'settle',
                S.settle,
                showsUserInterface: true,
              ),
              AndroidNotificationAction(
                'later',
                S.snooze,
                showsUserInterface: true,
              ),
            ],
            importance: Importance.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}
