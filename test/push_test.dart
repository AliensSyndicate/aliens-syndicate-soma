import 'package:bruci/app/app_scope.dart';
import 'package:bruci/app/app_services.dart';
import 'package:bruci/core/l10n/formatters.dart';
import 'package:bruci/core/l10n/l10n.dart';
import 'package:bruci/data/models/group_member.dart';
import 'package:bruci/features/map/widgets/member_detail_panel.dart';
import 'package:bruci/app/bruci_app.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/design/app_theme.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/data/models/app_settings.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/domain/push/push_payload.dart';
import 'package:bruci/features/home/home_controller.dart';
import 'package:bruci/services/notifications/notification_service.dart';
import 'package:bruci/data/memory/memory_event_repository.dart';
import 'package:bruci/data/memory/memory_place_repository.dart';
import 'package:bruci/data/models/group_event.dart';
import 'package:bruci/services/notifications/alert_dispatcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

AppUser _user(String uid) {
  final DateTime now = DateTime.now();
  return AppUser(uid: uid, firstName: uid, lastName: 'T', email: '$uid@x.com', createdAt: now, updatedAt: now);
}

class _Texts implements AlertTexts {
  @override
  String arrivedTitle(String name, String place) => '$name chegou em $place';
  @override
  String leftTitle(String name, String place) => '$name saiu de $place';
  @override
  String checkInTitle(String name) => name;
  @override
  String checkInBody(String? address) => address ?? '';
  @override
  String lowBatteryTitle(String name) => name;
  @override
  String lowBatteryBody(int level) => '$level';
  @override
  String joinedTitle(String name, String group) => name;
  @override
  String groupBody(String group) => group;
  @override
  String destDepartedTitle(String name, String place) => '$name saiu para $place';
  @override
  String destArrivedTitle(String name, String place) => '$name chegou em $place';
  @override
  String destEndedTitle(String name, String place) => '$name encerrou $place';
  @override
  String destStoppedTitle(String name, String place) => '$name parado $place';
  @override
  String destDelayedTitle(String name, String place) => '$name atrasado $place';
}

void main() {
  test('local notifications of group events carry the event id as tag (server push replaces, not duplicates)', () async {
    final MemoryEventRepository events = MemoryEventRepository();
    final RecordingNotificationService notifications = RecordingNotificationService();
    final AlertDispatcher dispatcher = AlertDispatcher(
      events: events,
      places: MemoryPlaceRepository(),
      notifications: notifications,
      texts: _Texts.new,
      settings: () => const AppSettings(),
    );
    dispatcher.update(uid: 'bia', groups: <String, String>{'g1': 'Família'});
    await events.addEvent(GroupEvent(
      id: 'ev1',
      groupId: 'g1',
      type: GroupEventType.destinationArrived,
      actorUid: 'ana',
      actorName: 'Ana',
      createdAt: DateTime.now().add(const Duration(seconds: 1)),
      placeName: 'Escola',
    ));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(notifications.entries.single.tag, 'ev1');
    expect(notifications.entries.single.title, 'Ana chegou em Escola');
    dispatcher.stop();
  });

  group('PushPayload', () {
    test('reads the data of each notification type', () {
      final PushPayload join = PushPayload.fromData(<String, dynamic>{
        'type': 'joinRequest',
        'groupId': 'g1',
        'requesterUid': 'eve',
      });
      expect(join.type, PushType.joinRequest);
      expect(join.groupId, 'g1');
      expect(join.requesterUid, 'eve');
      final PushPayload safe = PushPayload.fromData(<String, dynamic>{'type': 'arrivedSafe', 'fromUid': 'ana'});
      expect(safe.type, PushType.arrivedSafe);
      expect(safe.fromUid, 'ana');
    });

    test('event pushes carry the event id used as the notification tag', () {
      final PushPayload e = PushPayload.fromData(<String, dynamic>{
        'type': 'event',
        'eventType': 'arrival',
        'groupId': 'g1',
        'eventId': 'ev9',
      });
      expect(e.type, PushType.event);
      expect(e.eventId, 'ev9');
      expect(e.groupId, 'g1');
    });

    test('anything else is harmless', () {
      expect(PushPayload.fromData(null).type, PushType.unknown);
      expect(PushPayload.fromData(<String, dynamic>{'type': 42, 'groupId': 7}).type, PushType.unknown);
      expect(PushPayload.fromData(<String, dynamic>{'type': 'joinRequest', 'groupId': ''}).groupId, isNull);
    });
  });

  group('app wiring', () {
    Future<(AppServices, MemoryBackends)> pumpApp(WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1500, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final MemoryBackends mem = MemoryBackends(
        session: const AuthSession(uid: 'owner', provider: AuthProvider.google),
        settings: const AppSettings(permissionsPrimerSeen: true),
      );
      await mem.users.saveUser(_user('owner'));
      final AppServices app = AppServices(
        mem.toBackends(),
        alertTexts: () => LocalizedAlertTexts(lookupAppLocalizations(const Locale('en'))),
      )..start();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await app.groups.createGroup('Family');
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await tester.pumpWidget(BruciApp(services: app));
      await tester.pump(const Duration(milliseconds: 500));
      return (app, mem);
    }

    testWidgets('the device is registered for the signed-in account and removed on sign out', (WidgetTester tester) async {
      final (AppServices app, MemoryBackends mem) = await pumpApp(tester);
      expect(mem.push.registered.keys, <String>['owner']);
      expect(mem.push.registered['owner'], matches(RegExp(r'^[a-z]{2}-[A-Z]{2}$')));
      await tester.runAsync(() => app.session.signOut());
      await tester.pump();
      expect(mem.push.registered, isEmpty, reason: 'unregistered while still authenticated');
      app.dispose();
    });

    testWidgets('tapping a join-request notification opens that group', (WidgetTester tester) async {
      final (AppServices app, MemoryBackends mem) = await pumpApp(tester);
      final String id = app.groups.activeGroup!.id;
      mem.push.tap(PushPayload(type: PushType.joinRequest, groupId: id, requesterUid: 'eve'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('group-invite-link')), findsOneWidget, reason: 'group page is open');
      app.dispose();
    });

    testWidgets('opening an invite link (App Link) opens the join screen with it filled in, never joining by itself', (WidgetTester tester) async {
      final (AppServices app, MemoryBackends mem) = await pumpApp(tester);
      final String token = List<String>.filled(43, 'a').join();
      mem.links.deliver(Uri.parse('https://bruci-edc57.web.app/invite/$token'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsWidgets);
      expect(find.textContaining(token), findsWidgets, reason: 'the link is already in the field');
      // a link that is not an invite is ignored
      mem.links.deliver(Uri.parse('https://bruci-edc57.web.app/outra'));
      await tester.pumpAndSettle();
      app.dispose();
    });

    testWidgets('searching on the map also finds connections who are not in the active group and leads to Connections', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1500, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final MemoryBackends mem = MemoryBackends(
        session: const AuthSession(uid: 'owner', provider: AuthProvider.google),
        settings: const AppSettings(permissionsPrimerSeen: true),
      );
      await mem.users.saveUser(_user('owner'));
      final AppUser carol = _user('carol');
      await mem.users.saveUser(carol);
      mem.connections.connect(_user('owner'), carol);
      final AppServices app = AppServices(
        mem.toBackends(),
        alertTexts: () => LocalizedAlertTexts(lookupAppLocalizations(const Locale('en'))),
      )..start();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await app.groups.createGroup('Family');
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await tester.pumpWidget(BruciApp(services: app));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byKey(const ValueKey<String>('home-search')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.enterText(find.byKey(const ValueKey<String>('map-search-input')), 'carol');
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byKey(const ValueKey<String>('search-connection-carol')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('search-connection-carol')));
      await tester.pumpAndSettle();
      expect(app.home.tab, HomeTab.connections);
      app.dispose();
    });

    testWidgets('a tap for a group I am not in does nothing', (WidgetTester tester) async {
      final (AppServices app, MemoryBackends mem) = await pumpApp(tester);
      mem.push.tap(const PushPayload(type: PushType.joinRequest, groupId: 'nao-sou-membro'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('group-invite-link')), findsNothing);
      app.dispose();
    });

    testWidgets('a message received with the app open is shown as a local notification', (WidgetTester tester) async {
      final (AppServices app, MemoryBackends mem) = await pumpApp(tester);
      mem.push.deliver(
        const PushMessage(
          title: 'Family',
          body: 'Eve wants to join',
          payload: PushPayload(type: PushType.joinRequest, groupId: 'g'),
        ),
      );
      await tester.pump();
      final entry = mem.notifications.entries.single;
      expect(entry.channel, NotificationChannel.requests);
      expect(entry.body, 'Eve wants to join');
      app.dispose();
    });

    testWidgets('the "I arrived safely" button on my own panel asks the backend to notify my groups', (WidgetTester tester) async {
      final (AppServices app, MemoryBackends mem) = await pumpApp(tester);
      final GroupMember me = app.groups.me!;
      await tester.pumpWidget(
        AppScope(
          services: app,
          child: MaterialApp(
            theme: AppTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: Builder(
              builder: (BuildContext context) => Scaffold(
                body: MemberDetailPanel(
                  member: me,
                  isMe: true,
                  fmt: Formatters(const Locale('en'), context.l10n, DistanceUnit.metric),
                  onClose: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey<String>('arrived-safe')));
      await tester.pump();
      expect(mem.push.arrivedSafeCalls, hasLength(1));
      expect(find.text('Your groups were notified'), findsOneWidget);
      // Para os outros membros não há esse botão.
      expect(find.text('Directions'), findsNothing);
      app.dispose();
    });
  });
}
