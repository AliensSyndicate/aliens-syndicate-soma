import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

class Scheduled {
  final int id;
  final DateTime at;
  final String? title, body, payload;
  final List<AndroidNotificationAction> actions;
  Scheduled(
    this.id,
    this.at,
    this.title,
    this.body,
    this.payload,
    this.actions,
  );
}

class FakePlugin implements FlutterLocalNotificationsPlugin {
  final scheduled = <Scheduled>[];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
  @override
  Future<void> cancelAllPendingNotifications() async => scheduled.clear();
  @override
  Future<void> zonedSchedule({
    required int id,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails notificationDetails,
    required AndroidScheduleMode androidScheduleMode,
    String? title,
    String? body,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    scheduled.add(
      Scheduled(
        id,
        DateTime.fromMillisecondsSinceEpoch(
          scheduledDate.millisecondsSinceEpoch,
        ),
        title,
        body,
        payload,
        notificationDetails.android?.actions ?? const [],
      ),
    );
  }
}
