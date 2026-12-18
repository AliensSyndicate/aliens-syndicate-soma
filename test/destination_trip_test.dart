import 'package:bruci/app/app_services.dart';
import 'package:bruci/app/bruci_app.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/errors/app_exception.dart';
import 'package:bruci/core/l10n/generated/app_localizations.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/core/navigation/app_routes.dart';
import 'package:bruci/core/utils/geo.dart';
import 'package:bruci/data/models/app_settings.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/data/models/group.dart';
import 'package:bruci/data/models/group_event.dart';
import 'package:bruci/domain/plus/group_subscription.dart';
import 'package:bruci/domain/trips/destination_trip.dart';
import 'package:bruci/services/location/location_source.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const GeoCoordinate _home = GeoCoordinate(-23.55, -46.63);
final GeoCoordinate _dest = _home.offset(5000, 90);
final DateTime _t0 = DateTime(2026, 7, 1, 8);

DestinationTrip _trip() => DestinationTrip(
  id: 't1',
  uid: 'owner',
  name: 'School',
  destination: _dest,
  groupIds: const <String>['g1'],
  startedAt: _t0,
);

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

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  group('destination engine', () {
    const DestinationTripEngine engine = DestinationTripEngine();

    test('delay: once past the time the person predicted, one neutral notice; never after arriving', () {
      DestinationTrip t = DestinationTrip(
        id: 't2',
        uid: 'owner',
        name: 'School',
        destination: _dest,
        groupIds: const <String>['g1'],
        startedAt: _t0,
        expectedArrival: _t0.add(const Duration(minutes: 30)),
      );
      // no prediction: never delayed
      expect(engine.tick(_trip(), _t0.add(const Duration(hours: 5))).signals, isEmpty);
      // before the time: nothing
      expect(engine.tick(t, _t0.add(const Duration(minutes: 29))).signals, isEmpty);
      // after the time, even without a position (clock only): delayed once
      TripStep s = engine.tick(t, _t0.add(const Duration(minutes: 31)));
      expect(s.signals, <TripSignal>[TripSignal.delayed]);
      expect(s.trip.delayReported, isTrue);
      expect(engine.tick(s.trip, _t0.add(const Duration(minutes: 40))).signals, isEmpty);
      // poor accuracy still lets the clock decide
      s = engine.update(t, _home, 500, _t0.add(const Duration(minutes: 35)));
      expect(s.signals, <TripSignal>[TripSignal.delayed]);
      // arriving in time cancels the delay
      t = engine.update(t, _home, 10, _t0.add(const Duration(minutes: 1))).trip;
      t = engine.update(t, _home.offset(400, 90), 10, _t0.add(const Duration(minutes: 5))).trip;
      s = engine.update(t, _dest, 10, _t0.add(const Duration(minutes: 20)));
      expect(s.signals, contains(TripSignal.arrived));
      expect(engine.tick(s.trip, _t0.add(const Duration(hours: 2))).signals, isEmpty);
      // survives being saved on the device
      expect(DestinationTrip.fromMap(t.toMap())!.expectedArrival, t.expectedArrival);
    });

    test('departs only after moving away from where it started, and arrives only after departing', () {
      DestinationTrip t = _trip();
      // first fix just records the origin
      TripStep s = engine.update(t, _home, 10, _t0.add(const Duration(minutes: 1)));
      expect(s.signals, isEmpty);
      t = s.trip;
      expect(t.origin, _home);
      // inside the destination radius BEFORE departing does not count as arrival
      s = engine.update(t, _home.offset(50, 0), 10, _t0.add(const Duration(minutes: 2)));
      expect(s.signals, isEmpty);
      s = engine.update(t, _home.offset(500, 90), 10, _t0.add(const Duration(minutes: 5)));
      expect(s.signals, <TripSignal>[TripSignal.departed]);
      t = s.trip;
      expect(t.hasDeparted, isTrue);
      // departure is reported once
      s = engine.update(t, _home.offset(1500, 90), 10, _t0.add(const Duration(minutes: 8)));
      expect(s.signals, isEmpty);
      s = engine.update(t, _dest.offset(60, 0), 10, _t0.add(const Duration(minutes: 20)));
      expect(s.signals, <TripSignal>[TripSignal.arrived]);
      expect(s.trip.status, TripStatus.arrived);
      // nothing more happens afterwards
      expect(engine.update(s.trip, _dest, 10, _t0.add(const Duration(minutes: 30))).signals, isEmpty);
    });

    test('a long stop on the way gives one neutral notice, and moving on re-arms it', () {
      DestinationTrip t = engine.update(_trip(), _home, 10, _t0).trip;
      t = engine.update(t, _home.offset(500, 90), 10, _t0.add(const Duration(minutes: 5))).trip; // departed
      final GeoCoordinate stop = _home.offset(1500, 90);
      t = engine.update(t, stop, 10, _t0.add(const Duration(minutes: 10))).trip; // stops here
      TripStep s = engine.update(t, stop.offset(20, 0), 10, _t0.add(const Duration(minutes: 30)));
      expect(s.signals, isEmpty, reason: 'only 20 minutes so far');
      s = engine.update(s.trip, stop.offset(30, 0), 10, _t0.add(const Duration(minutes: 41)));
      expect(s.signals, <TripSignal>[TripSignal.stopped]);
      s = engine.update(s.trip, stop, 10, _t0.add(const Duration(minutes: 90)));
      expect(s.signals, isEmpty, reason: 'reported once per stop');
      // moves on, stops somewhere else for long enough: a new notice
      t = engine.update(s.trip, _home.offset(2500, 90), 10, _t0.add(const Duration(minutes: 100))).trip;
      s = engine.update(t, _home.offset(2510, 90), 10, _t0.add(const Duration(minutes: 140)));
      expect(s.signals, <TripSignal>[TripSignal.stopped]);
      // never at the destination
      expect(engine.update(s.trip, _dest, 10, _t0.add(const Duration(minutes: 150))).signals, <TripSignal>[TripSignal.arrived]);
    });

    test('imprecise fixes are ignored, and a forgotten trip expires by itself', () {
      final DestinationTrip t = _trip();
      expect(engine.update(t, _home, 500, _t0).trip.origin, isNull);
      final TripStep s = engine.update(t, _home, 10, _t0.add(const Duration(hours: 13)));
      expect(s.signals, <TripSignal>[TripSignal.expired]);
      expect(s.trip.status, TripStatus.ended);
    });

    test('a trip survives being saved and restored', () {
      final DestinationTrip t = engine.update(_trip(), _home, 10, _t0).trip;
      final DestinationTrip? back = DestinationTrip.fromMap(t.toMap());
      expect(back?.name, 'School');
      expect(back?.origin, _home);
      expect(back?.groupIds, <String>['g1']);
      expect(DestinationTrip.fromMap(null), isNull);
    });
  });

  group('trip controller', () {
    Future<(AppServices, MemoryBackends, Group)> ready({bool plus = true}) async {
      final MemoryBackends mem = MemoryBackends(
        session: const AuthSession(uid: 'owner', provider: AuthProvider.google),
        settings: const AppSettings(permissionsPrimerSeen: true),
      );
      final DateTime now = DateTime.now();
      await mem.users.saveUser(AppUser(
        uid: 'owner',
        firstName: 'Ana',
        lastName: 'T',
        email: 'a@x.com',
        createdAt: now,
        updatedAt: now,
      ));
      final AppServices app = AppServices(
        mem.toBackends(),
        alertTexts: () => LocalizedAlertTexts(lookupAppLocalizations(const Locale('en'))),
      )..start();
      await _settle();
      final Group g = await app.groups.createGroup('Family');
      if (plus) mem.subscriptions.grant(_plus(g.id));
      await _settle();
      return (app, mem, g);
    }

    Future<void> fix(AppServices app, GeoCoordinate c, int minutes) async {
      await app.tracker.handleFix(LocationFix(
        coordinate: c,
        accuracyMeters: 10,
        speedMps: 5,
        headingDegrees: 0,
        timestamp: DateTime.now().add(Duration(minutes: minutes)),
      ));
      await _settle();
    }

    test('a trip with a predicted time warns the group once, by itself, when that time passes', () async {
      final (AppServices app, MemoryBackends mem, Group g) = await ready();
      await app.trips.start(
        name: 'School',
        destination: _dest,
        groupIds: <String>{g.id},
        expectedIn: const Duration(milliseconds: 100),
      );
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      expect(
        mem.events.events.values.where((GroupEvent e) => e.type == GroupEventType.destinationDelayed),
        hasLength(1),
      );
      expect(app.trips.active!.delayReported, isTrue);
      await app.trips.end();
    });

    test('leaving and arriving warn the chosen Plus group, then the trip is over', () async {
      final (AppServices app, MemoryBackends mem, Group g) = await ready();
      await app.trips.start(name: 'School', destination: _dest, groupIds: <String>{g.id});
      expect(app.trips.active, isNotNull);

      await fix(app, _home, 0);
      await fix(app, _home.offset(800, 90), 5);
      await fix(app, _dest, 30);

      final List<GroupEventType> types = mem.events.events.values.map((GroupEvent e) => e.type).toList();
      expect(types, containsAllInOrder(<GroupEventType>[
        GroupEventType.destinationDeparted,
        GroupEventType.destinationArrived,
      ]));
      expect(
        mem.events.events.values.where((GroupEvent e) => e.type == GroupEventType.destinationArrived).single.placeName,
        'School',
      );
      expect(
        mem.events.events.values.every((GroupEvent e) => e.coordinate == null || e.type == GroupEventType.arrival),
        isTrue,
        reason: 'destination warnings never carry coordinates',
      );
      expect(app.trips.active, isNull, reason: 'arriving ends the trip');
      app.dispose();
    });

    test('ending a trip tells the group, and restarting the app restores a trip in progress', () async {
      final (AppServices app, MemoryBackends mem, Group g) = await ready();
      await app.trips.start(name: 'School', destination: _dest, groupIds: <String>{g.id});
      app.trips.bind(null);
      expect(app.trips.active, isNull);
      app.trips.bind('owner');
      expect(app.trips.active?.name, 'School', reason: 'kept on the device');
      await app.trips.end();
      expect(app.trips.active, isNull);
      expect(mem.events.events.values.map((GroupEvent e) => e.type), contains(GroupEventType.destinationEnded));
      app.dispose();
    });

    test('a common group cannot use it; a group the person does not share with neither', () async {
      final (AppServices app, _, Group g) = await ready(plus: false);
      expect(app.trips.eligibleGroups, isEmpty);
      await expectLater(
        app.trips.start(name: 'School', destination: _dest, groupIds: <String>{g.id}),
        throwsA(isA<AppException>()),
      );
      expect(app.trips.active, isNull);
      app.dispose();
    });

    testWidgets('the screen starts a trip from a saved place, shows it, and ends it', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1500, 2800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      late AppServices app;
      late Group g;
      await tester.runAsync(() async {
        final (AppServices a, MemoryBackends _, Group gr) = await ready();
        app = a;
        g = gr;
        await app.groups.savePlace(name: 'School', center: _dest, radiusMeters: 150, shareWith: <String>{gr.id});
        await _settle();
      });
      await tester.pumpWidget(BruciApp(services: app));
      await tester.pump(const Duration(milliseconds: 500));
      app.navigatorKey.currentState!.pushNamed(AppRoutes.trip);
      await tester.pumpAndSettle();

      expect(find.byKey(ValueKey<String>('trip-group-${g.id}')), findsOneWidget);
      await tester.tap(find.text('School').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('trip-start')));
      await tester.pumpAndSettle();
      expect(app.trips.active?.name, 'School');
      expect(find.byKey(const ValueKey<String>('trip-active')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('trip-end')));
      await tester.pumpAndSettle();
      expect(app.trips.active, isNull);
      expect(find.byKey(const ValueKey<String>('trip-start')), findsOneWidget);
      app.dispose();
    });
  });
}
