import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../design/tokens/strings.dart';
import '../finance/domain/dates.dart';
import '../finance/domain/ledger.dart';
import 'background_settle.dart';
import 'message.dart';

const _category = 'due', _incomeCategory = 'income';

class Reminders {
  final action = ValueNotifier<NotificationResponse?>(null);
  final FlutterLocalNotificationsPlugin plugin;
  Future<void> Function(String id)? onSettle;
  Reminders({FlutterLocalNotificationsPlugin? plugin})
    : plugin = plugin ?? FlutterLocalNotificationsPlugin();
  Future<void>? _initializing;
  Future<void> init() => _initializing ??= _init();
  Future<void> _init() async {
    listenForSettle((id) => onSettle?.call(id));
    await plugin.initialize(
      onDidReceiveNotificationResponse: (r) => action.value = r,
      onDidReceiveBackgroundNotificationResponse: settleFromNotification,
      settings: InitializationSettings(
        android: const AndroidInitializationSettings('ic_reminder'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
          notificationCategories: [
            DarwinNotificationCategory(
              _category,
              actions: [
                DarwinNotificationAction.plain(settleAction, S.markPaid),
              ],
            ),
            DarwinNotificationCategory(
              _incomeCategory,
              actions: [
                DarwinNotificationAction.plain(settleAction, S.markReceived),
              ],
            ),
          ],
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
  Future<void> schedule(Ledger book) {
    final task = _queue.then((_) async {
      await _initializing;
      await _schedule(book);
    });
    _queue = task.catchError((Object _) {});
    return task;
  }

  Future<void> _schedule(Ledger book) async {
    final now = DateTime.now();
    final pending = <(DateTime, Occurrence)>[];
    for (final o in book.range(addDays(now, -1), addMonths(now, 14))) {
      final offset = o.bill.reminder;
      if (offset == null || o.remaining == 0) continue;
      final d = o.bill.due;
      final when = DateTime(d.year, d.month, d.day, 0, offset);
      if (when.isAfter(now)) pending.add((when, o));
    }
    pending.sort((a, b) => a.$1.compareTo(b.$1));
    await plugin.cancelAllPendingNotifications();
    for (final (index, (at, item)) in pending.take(60).indexed) {
      final message = reminderMessage(item, at);
      await plugin.zonedSchedule(
        id: index,
        title: message.title,
        body: message.body,
        payload: item.id,
        scheduledDate: tz.TZDateTime.from(at, tz.UTC),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'due',
            S.channel,
            actions: [AndroidNotificationAction(settleAction, message.action)],
            importance: Importance.high,
          ),
          iOS: DarwinNotificationDetails(
            categoryIdentifier: item.bill.income ? _incomeCategory : _category,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}
