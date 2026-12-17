import 'package:bruci/app/app_services.dart';
import 'package:bruci/app/bruci_app.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/l10n/generated/app_localizations.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/core/navigation/app_routes.dart';
import 'package:bruci/core/utils/geo.dart';
import 'package:bruci/data/models/app_settings.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/data/models/group.dart';
import 'package:bruci/data/models/location_point.dart';
import 'package:bruci/data/models/place.dart';
import 'package:bruci/domain/history/history_timeline.dart';
import 'package:bruci/domain/history/travel_report.dart';
import 'package:bruci/domain/plus/group_subscription.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const GeoCoordinate _home = GeoCoordinate(-23.55, -46.63);

LocationPoint _p(String id, GeoCoordinate c, DateTime t, {double speed = 0}) => LocationPoint(
  id: id,
  coordinate: c,
  accuracyMeters: 10,
  speedMps: speed,
  timestamp: t,
);

Place _work(GeoCoordinate c) => Place(
  id: 'work',
  groupId: '',
  name: 'Work',
  center: c,
  radiusMeters: 150,
  createdBy: 'owner',
  createdAt: DateTime(2026),
);

/// Home for 20 min, a drive, then Work for 30 min.
List<LocationPoint> _day(DateTime d, GeoCoordinate work) => <LocationPoint>[
  _p('a', _home, d),
  _p('b', _home, d.add(const Duration(minutes: 20))),
  _p('c', _home.offset(2000, 0), d.add(const Duration(minutes: 26)), speed: 12),
  _p('d', work, d.add(const Duration(minutes: 40))),
  _p('e', work, d.add(const Duration(minutes: 70))),
];

GroupSubscription _plus(String groupId) {
  final DateTime now = DateTime.now();
  return GroupSubscription(
    groupId: groupId,
    ownerUid: 'owner',
    maxMembers: 10,
    paidThrough: now.add(const Duration(days: 20)),
    activeUntil: now.add(const Duration(days: 27)),
    deleteAfter: now.add(const Duration(days: 34)),
  );
}

void main() {
  group('travel report', () {
    final GeoCoordinate workAt = _home.offset(4000, 0);

    test('adds up distance, time moving, time stopped and the saved places visited', () {
      final DateTime d = DateTime(2026, 7, 1, 8);
      final Place work = _work(workAt);
      final List<TimelineEntry> timeline = const HistoryTimelineBuilder().build(_day(d, workAt), <Place>[work]);
      final TravelReport r = const TravelReportBuilder().build(timeline);
      expect(r.trips, 1);
      expect(r.distanceMeters, greaterThan(3500));
      expect(r.distanceMeters, lessThan(4500));
      expect(r.movingTime, greaterThan(Duration.zero));
      expect(r.places.single.place.id, 'work');
      expect(r.places.single.visits, 1);
      expect(r.places.single.totalTime, const Duration(minutes: 30));
      expect(r.otherStops, 1, reason: 'the stay at home is not a saved place here');
      expect(r.topSpeedMps, 12);
    });

    test('several days add up and an empty period is empty', () {
      final Place work = _work(workAt);
      final List<TimelineEntry> two = <TimelineEntry>[
        ...const HistoryTimelineBuilder().build(_day(DateTime(2026, 7, 1, 8), workAt), <Place>[work]),
        ...const HistoryTimelineBuilder().build(_day(DateTime(2026, 7, 2, 8), workAt), <Place>[work]),
      ];
      final TravelReport r = const TravelReportBuilder().build(two);
      expect(r.trips, 2);
      expect(r.places.single.visits, 2);
      expect(r.places.single.totalTime, const Duration(minutes: 60));
      expect(const TravelReportBuilder().build(const <TimelineEntry>[]).isEmpty, isTrue);
    });
  });

  group('history screen', () {
    Future<(AppServices, MemoryBackends, Group)> pumpApp(WidgetTester tester, {required bool plus}) async {
      await tester.binding.setSurfaceSize(const Size(1500, 2800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final DateTime now = DateTime.now();
      late AppServices app;
      late MemoryBackends mem;
      late Group group;
      await tester.runAsync(() async {
        mem = MemoryBackends(
          session: const AuthSession(uid: 'owner', provider: AuthProvider.google),
          settings: const AppSettings(permissionsPrimerSeen: true),
        );
        await mem.users.saveUser(AppUser(
          uid: 'owner',
          firstName: 'Ana',
          lastName: 'T',
          email: 'a@x.com',
          createdAt: now,
          updatedAt: now,
        ));
        app = AppServices(
          mem.toBackends(),
          alertTexts: () => LocalizedAlertTexts(lookupAppLocalizations(const Locale('en'))),
        )..start();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        group = await app.groups.createGroup('Family');
        final DateTime today = DateTime(now.year, now.month, now.day, 6);
        await mem.history.appendPoints(group.id, 'owner', _day(today, _home.offset(4000, 0)));
        if (plus) mem.subscriptions.grant(_plus(group.id));
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await tester.pumpWidget(BruciApp(services: app));
      await tester.pump(const Duration(milliseconds: 500));
      app.navigatorKey.currentState!.pushNamed(
        AppRoutes.memberHistory,
        arguments: const MemberHistoryArgs('owner'),
      );
      await tester.pumpAndSettle();
      return (app, mem, group);
    }

    testWidgets('a common group sees the Plus explanation instead of the history', (WidgetTester tester) async {
      final (AppServices app, _, _) = await pumpApp(tester, plus: false);
      expect(find.text('History is a Plus feature'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('history-day-summary')), findsNothing);
      app.dispose();
    });

    testWidgets('a Plus group shows the day, the period report and lets me erase my history', (WidgetTester tester) async {
      final (AppServices app, MemoryBackends mem, Group g) = await pumpApp(tester, plus: true);
      expect(find.byKey(const ValueKey<String>('history-day-summary')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('history-period')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('history-report')), findsOneWidget);
      expect(find.text('Trips'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('history-period-30')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('history-report')), findsOneWidget);
      await tester.tapAt(const Offset(10, 10)); // close the sheet
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('history-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete my history').last);
      await tester.pumpAndSettle();
      expect(mem.history.points.values, isEmpty);
      expect(g.id, isNotEmpty);
      app.dispose();
    });
  });
}
