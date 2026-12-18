import 'package:bruci/app/app_services.dart';
import 'package:bruci/app/bruci_app.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/errors/app_exception.dart';
import 'package:bruci/core/l10n/generated/app_localizations.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/core/navigation/app_routes.dart';
import 'package:bruci/core/utils/clock.dart';
import 'package:bruci/data/models/app_settings.dart';
import 'package:bruci/features/schedule/schedule_controller.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/data/models/group.dart';
import 'package:bruci/domain/plus/group_subscription.dart';
import 'package:bruci/domain/schedule/sharing_schedule.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 30));

// 2026-07-06 is a Monday.
DateTime _at(int day, int h, [int m = 0]) => DateTime(2026, 7, 5 + day, h, m);

Future<(AppServices, MemoryBackends, Group)> _ready({bool plus = true}) async {
  final MemoryBackends mem = MemoryBackends(
    session: const AuthSession(uid: 'owner', provider: AuthProvider.google),
    settings: const AppSettings(permissionsPrimerSeen: true),
  );
  final DateTime now = DateTime.now();
  await mem.users.saveUser(AppUser(
    uid: 'owner', firstName: 'Ana', lastName: 'T', email: 'a@x.com', createdAt: now, updatedAt: now,
  ));
  final AppServices app = AppServices(
    mem.toBackends(),
    alertTexts: () => LocalizedAlertTexts(lookupAppLocalizations(const Locale('en'))),
  )..start();
  await _settle();
  final Group g = await app.groups.createGroup('Family');
  if (plus) {
    mem.subscriptions.grant(GroupSubscription(
      groupId: g.id,
      ownerUid: 'owner',
      maxMembers: 10,
      paidThrough: now.add(const Duration(days: 20)),
      activeUntil: now.add(const Duration(days: 27)),
      deleteAfter: now.add(const Duration(days: 34)),
    ));
  }
  await _settle();
  return (app, mem, g);
}

class _FakeClock implements Clock {
  _FakeClock(this.value);
  DateTime value;
  @override
  DateTime now() => value;
}

/// The app's own controller reads the real clock; tests drive their own.
ScheduleController _scheduler(AppServices app, MemoryBackends mem, _FakeClock clock) =>
    ScheduleController(groups: app.groups, cache: mem.cache, clock: clock, tick: const Duration(days: 1));

void main() {
  group('schedule window', () {
    const SharingSchedule work = SharingSchedule(
      groupId: 'g', days: <int>{1, 2, 3, 4, 5}, startMinutes: 8 * 60, endMinutes: 18 * 60,
    );

    test('is open only on the chosen days between start and end', () {
      expect(work.isOpenAt(_at(1, 8)), isTrue);
      expect(work.isOpenAt(_at(1, 17, 59)), isTrue);
      expect(work.isOpenAt(_at(1, 18)), isFalse);
      expect(work.isOpenAt(_at(1, 7, 59)), isFalse);
      expect(work.isOpenAt(_at(6, 12)), isFalse, reason: 'Saturday');
      expect(work.copyWith(enabled: false).isOpenAt(_at(1, 12)), isFalse);
      expect(work.copyWith(days: <int>{}).isOpenAt(_at(1, 12)), isFalse);
    });

    test('a window past midnight belongs to the day it starts on', () {
      const SharingSchedule night = SharingSchedule(
        groupId: 'g', days: <int>{5}, startMinutes: 22 * 60, endMinutes: 2 * 60, // Friday 22:00 - 02:00
      );
      expect(night.overnight, isTrue);
      expect(night.isOpenAt(_at(5, 23)), isTrue);
      expect(night.isOpenAt(_at(6, 1)), isTrue, reason: 'Saturday early morning');
      expect(night.isOpenAt(_at(6, 3)), isFalse);
      expect(night.isOpenAt(_at(5, 1)), isFalse, reason: 'Friday early morning belongs to Thursday night');
      expect(night.isOpenAt(_at(7, 1)), isFalse);
    });

    test('survives being saved and restored', () {
      final SharingSchedule? back = SharingSchedule.fromMap(work.toMap());
      expect(back?.days, work.days);
      expect(back?.startMinutes, 480);
      expect(SharingSchedule.fromMap(null), isNull);
    });
  });

  group('schedule controller', () {
    test('turns sharing on and off at the window edges, and only on the edges', () async {
      final (AppServices app, MemoryBackends mem, Group g) = await _ready();
      final _FakeClock clock = _FakeClock(_at(1, 7)); // Monday before the window
      final ScheduleController sched = _scheduler(app, mem, clock);
      await _settle();
      await sched.save(SharingSchedule(
        groupId: g.id, days: const <int>{1}, startMinutes: 8 * 60, endMinutes: 18 * 60,
      ));
      await _settle();
      expect(app.groups.sharingIn(g.id), isFalse);
      clock.value = _at(1, 9);
      await sched.evaluate();
      await _settle();
      expect(app.groups.sharingIn(g.id), isTrue);

      // a manual pause inside the window is respected until the next edge
      await app.groups.setLocationSharing(g.id, enabled: false);
      await _settle();
      clock.value = _at(1, 10);
      await sched.evaluate();
      await _settle();
      expect(app.groups.sharingIn(g.id), isFalse);
      clock.value = _at(1, 19);
      await sched.evaluate();
      clock.value = _at(2, 9); // Tuesday: closed
      await sched.evaluate();
      await _settle();
      expect(app.groups.sharingIn(g.id), isFalse);
      clock.value = _at(8, 9); // next Monday: open again
      await sched.evaluate();
      await _settle();
      expect(app.groups.sharingIn(g.id), isTrue);
      sched.dispose();
      app.dispose();
    });

    test('does nothing without Plus, and a schedule cannot be saved in a common group', () async {
      final (AppServices app, _, Group g) = await _ready(plus: false);
      await expectLater(
        app.schedule.save(SharingSchedule(groupId: g.id, days: const <int>{1}, startMinutes: 0, endMinutes: 60)),
        throwsA(isA<AppException>()),
      );
      expect(app.schedule.of(g.id), isNull);
      app.dispose();
    });

    test('does not fight a temporary sharing window, and removing the schedule forgets it', () async {
      final (AppServices app, MemoryBackends mem, Group g) = await _ready();
      final _FakeClock clock = _FakeClock(_at(2, 12)); // Tuesday: closed
      final ScheduleController sched = _scheduler(app, mem, clock);
      await _settle();
      await sched.save(SharingSchedule(
        groupId: g.id, days: const <int>{1}, startMinutes: 8 * 60, endMinutes: 18 * 60,
      ));
      await app.groups.setLocationSharing(g.id, enabled: false);
      await _settle();
      await app.groups.startTemporarySharing(const Duration(hours: 1));
      await _settle();
      await sched.evaluate();
      await _settle();
      expect(app.groups.sharingIn(g.id), isTrue);
      await sched.remove(g.id);
      expect(sched.of(g.id), isNull);
      sched.dispose();
      app.dispose();
    });
  });

  testWidgets('the screen saves a schedule for a Plus group', (WidgetTester tester) async {
    const MethodChannel paths = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(paths, (MethodCall call) async => '/tmp');
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(paths, null));
    await tester.binding.setSurfaceSize(const Size(1500, 2800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    late AppServices app;
    late Group g;
    await tester.runAsync(() async {
      final (AppServices a, MemoryBackends _, Group gr) = await _ready();
      app = a;
      g = gr;
    });
    await tester.pumpWidget(BruciApp(services: app));
    await tester.pump(const Duration(milliseconds: 500));
    app.navigatorKey.currentState!.pushNamed(AppRoutes.schedule, arguments: g.id);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('schedule-day-6')));
    await tester.pump();
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const ValueKey<String>('schedule-save')));
      await _settle();
    });
    await tester.pumpAndSettle();
    final SharingSchedule? saved = app.schedule.of(g.id);
    expect(saved?.days, <int>{1, 2, 3, 4, 5, 6});
    expect(saved?.startMinutes, 480);
    app.dispose();
  });
}
