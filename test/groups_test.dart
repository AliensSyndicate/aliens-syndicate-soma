import 'package:bruci/app/app_services.dart';
import 'package:bruci/app/bruci_app.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/errors/app_exception.dart';
import 'package:bruci/core/l10n/generated/app_localizations.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/data/memory/memory_circle_repository.dart';
import 'package:bruci/data/models/app_settings.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/data/models/circle.dart';
import 'package:bruci/data/models/circle_member.dart';
import 'package:bruci/data/models/connection_profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

AppUser _user(String uid, String first) {
  final DateTime now = DateTime.now();
  return AppUser(
    uid: uid,
    firstName: first,
    lastName: 'Test',
    email: '$uid@example.com',
    createdAt: now,
    updatedAt: now,
  );
}

Matcher _code(AppErrorCode code) => throwsA(
  isA<AppException>().having((AppException e) => e.code, 'code', code),
);

/// A group owned by `a`, with every uid in [others] added: `a` is connected
/// with each of them first, as the rules require.
Future<(MemoryCircleRepository, Circle)> _group(List<String> others) async {
  final MemoryCircleRepository repo = MemoryCircleRepository();
  final AppUser owner = _user('a', 'Ana');
  final Circle group = await repo.createCircle(
    name: 'Family',
    owner: owner,
  );
  for (final String uid in others) {
    final AppUser other = _user(uid, uid.toUpperCase());
    repo.connections.connect(owner, other);
    await repo.addMember(group.id, adder: owner, person: ConnectionProfile.of(other));
  }
  return (repo, repo.circles[group.id]!);
}

Future<List<String>> _memberUids(MemoryCircleRepository repo, String id) async =>
    (await repo.watchMembers(id).first).map((CircleMember m) => m.uid).toList()
      ..sort();

void main() {
  group('any member can remove another, no vote', () {
    test('removal is immediate and needs nobody else', () async {
      final (MemoryCircleRepository repo, Circle g) = await _group(<String>['b', 'c', 'd']);
      await repo.removeMember(g.id, 'd');
      expect(await _memberUids(repo, g.id), <String>['a', 'b', 'c']);
      expect(repo.circles[g.id]!.memberIds, <String>['a', 'b', 'c']);
    });

    test('someone who is not the creator can remove the creator too', () async {
      final (MemoryCircleRepository repo, Circle g) = await _group(<String>['b', 'c']);
      await repo.removeMember(g.id, 'a');
      expect(await _memberUids(repo, g.id), <String>['b', 'c']);
    });

    test('removing somebody who is not in the group is refused', () async {
      final (MemoryCircleRepository repo, Circle g) = await _group(<String>['b']);
      await expectLater(repo.removeMember(g.id, 'zzz'), _code(AppErrorCode.notFound));
    });
  });

  group('the group lives until its last member leaves', () {
    test('it stays while anyone is still in it', () async {
      final (MemoryCircleRepository repo, Circle g) = await _group(<String>['b', 'c']);
      await repo.leaveCircle(g.id, 'a');
      await repo.leaveCircle(g.id, 'b');
      expect(repo.circles[g.id]!.memberIds, <String>['c']);
      expect(await _memberUids(repo, g.id), <String>['c']);
    });

    test('it is deleted, with its members, when the last one leaves', () async {
      final (MemoryCircleRepository repo, Circle g) = await _group(<String>['b']);
      await repo.leaveCircle(g.id, 'a');
      await repo.leaveCircle(g.id, 'b');
      expect(repo.circles[g.id], isNull);
      expect(await repo.watchMembers(g.id).first, isEmpty);
    });
  });

  group('no administrator', () {
    test('any member edits the group; the last one leaving deletes it', () async {
      final (MemoryCircleRepository repo, Circle g) = await _group(<String>['b']);
      await repo.updateGroup(g.id, name: '  Casa  ', description: 'Só nós');
      final Circle edited = repo.circles[g.id]!;
      expect((edited.name, edited.description), ('Casa', 'Só nós'));

      // The creator can leave first: nobody has to be made admin.
      await repo.leaveCircle(g.id, 'a');
      expect(repo.circles[g.id]!.memberIds, <String>['b']);
      await repo.leaveCircle(g.id, 'b');
      expect(repo.circles[g.id], isNull);
    });
  });

  group('a group holds at most ${Circle.maxMembers} people', () {
    test('the 52nd person is refused, a place frees up after a removal', () async {
      final (MemoryCircleRepository repo, Circle g) = await _group(
        <String>[for (int i = 1; i < Circle.maxMembers; i++) 'm$i'],
      );
      expect(g.memberIds.length, Circle.maxMembers);
      expect(g.isFull, isTrue);

      final AppUser owner = _user('a', 'Ana');
      final AppUser extra = _user('extra', 'Extra');
      repo.connections.connect(owner, extra);
      await expectLater(
        repo.addMember(g.id, adder: owner, person: ConnectionProfile.of(extra)),
        _code(AppErrorCode.groupFull),
      );

      await repo.removeMember(g.id, 'm1');
      await repo.addMember(g.id, adder: owner, person: ConnectionProfile.of(extra));
      expect(repo.circles[g.id]!.memberIds.length, Circle.maxMembers);
    });
  });

  group('only connections can be added', () {
    test('someone who is not a connection is refused', () async {
      final (MemoryCircleRepository repo, Circle g) = await _group(<String>[]);
      await expectLater(
        repo.addMember(g.id, adder: _user('a', 'Ana'), person: ConnectionProfile.of(_user('x', 'Xavi'))),
        _code(AppErrorCode.notConnected),
      );
      expect(await _memberUids(repo, g.id), <String>['a']);
    });

    test('a connection is added, once, and shares nothing until they choose to', () async {
      final (MemoryCircleRepository repo, Circle g) = await _group(<String>[]);
      final AppUser ana = _user('a', 'Ana');
      final AppUser xavi = _user('x', 'Xavi');
      repo.connections.connect(ana, xavi);
      await repo.addMember(g.id, adder: ana, person: ConnectionProfile.of(xavi));

      expect(await _memberUids(repo, g.id), <String>['a', 'x']);
      final CircleMember added = (await repo.watchMembers(g.id).first).firstWhere((CircleMember m) => m.uid == 'x');
      expect(added.sharingLocation, isFalse);
      await expectLater(
        repo.addMember(g.id, adder: ana, person: ConnectionProfile.of(xavi)),
        _code(AppErrorCode.alreadyMember),
      );
    });

    test('being connected with someone else in the group is not enough', () async {
      final (MemoryCircleRepository repo, Circle g) = await _group(<String>['b']);
      // b is connected with x, but a (the one adding) is not.
      repo.connections.connect(_user('b', 'B'), _user('x', 'Xavi'));
      await expectLater(
        repo.addMember(g.id, adder: _user('a', 'Ana'), person: ConnectionProfile.of(_user('x', 'Xavi'))),
        _code(AppErrorCode.notConnected),
      );
      // b can add them, being the connection.
      await repo.addMember(g.id, adder: _user('b', 'B'), person: ConnectionProfile.of(_user('x', 'Xavi')));
      expect(await _memberUids(repo, g.id), <String>['a', 'b', 'x']);
    });

    test('someone outside the group cannot add people to it', () async {
      final (MemoryCircleRepository repo, Circle g) = await _group(<String>[]);
      final AppUser outsider = _user('o', 'Olga');
      final AppUser xavi = _user('x', 'Xavi');
      repo.connections.connect(outsider, xavi);
      await expectLater(
        repo.addMember(g.id, adder: outsider, person: ConnectionProfile.of(xavi)),
        _code(AppErrorCode.permissionDenied),
      );
    });

    test('connections are listed by name', () async {
      final MemoryCircleRepository repo = MemoryCircleRepository();
      final AppUser ana = _user('a', 'Ana');
      repo.connections.connect(ana, _user('z', 'Zoe'));
      repo.connections.connect(_user('b', 'Bia'), ana);
      final List<ConnectionProfile> mine = await repo.connections.watchConnections('a').first;
      expect(mine.map((ConnectionProfile p) => p.firstName), <String>['Bia', 'Zoe']);
      expect(await repo.connections.watchConnections('z').first, hasLength(1));
      expect(await repo.connections.watchConnections('nobody').first, isEmpty);
    });
  });

  group('Groups page', () {
    Future<AppServices> pumpApp(WidgetTester tester, MemoryBackends mem) async {
      // Big enough for the whole detail page, whose lists build only what is on screen.
      await tester.binding.setSurfaceSize(const Size(1500, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await mem.users.saveUser(_user('owner', 'Ana'));
      final AppServices app = AppServices(
        mem.toBackends(),
        alertTexts: () => LocalizedAlertTexts(lookupAppLocalizations(const Locale('en'))),
      )..start();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await app.circles.createCircle('Family');
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await tester.pumpWidget(BruciApp(services: app));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byKey(const ValueKey<String>('nav-groups')));
      await tester.pumpAndSettle();
      return app;
    }

    MemoryBackends backends() => MemoryBackends(
      session: const AuthSession(uid: 'owner', provider: AuthProvider.google),
      settings: const AppSettings(permissionsPrimerSeen: true),
    );

    testWidgets('lists my groups with their member counts and opens the details', (WidgetTester tester) async {
      final AppServices app = await pumpApp(tester, backends());
      final String id = app.circles.activeCircle!.id;

      expect(find.text('Family'), findsOneWidget);
      expect(find.text('1 member'), findsOneWidget);

      await tester.tap(find.byKey(ValueKey<String>('group-$id')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('group-edit')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('group-add-people')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('group-sharing')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('group-leave')), findsOneWidget);
      expect(find.textContaining('Admin'), findsNothing, reason: 'there are no administrators');
      app.dispose();
    });

    testWidgets('there is no way to find or join a group', (WidgetTester tester) async {
      final AppServices app = await pumpApp(tester, backends());
      expect(find.byKey(const ValueKey<String>('groups-search')), findsNothing);
      expect(find.byKey(const ValueKey<String>('groups-find')), findsNothing);
      expect(find.byKey(const ValueKey<String>('groups-create')), findsOneWidget);
      app.dispose();
    });

    testWidgets('creating a group has two steps: details, then members picked from connections', (WidgetTester tester) async {
      final MemoryBackends mem = backends();
      final AppServices app = await pumpApp(tester, mem);
      mem.connections.connect(_user('owner', 'Ana'), _user('bia', 'Bia'));
      mem.connections.connect(_user('owner', 'Ana'), _user('caio', 'Caio'));

      await tester.tap(find.byKey(const ValueKey<String>('groups-create')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('group-photo')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('group-description')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('pick-bia')), findsNothing, reason: 'members come in the second step');

      // A name is required to continue.
      await tester.tap(find.byKey(const ValueKey<String>('group-continue')));
      await tester.pumpAndSettle();
      expect(find.text('Enter a name for the group'), findsOneWidget);

      await tester.enterText(find.byKey(const ValueKey<String>('group-name')), 'Trip');
      await tester.enterText(find.byKey(const ValueKey<String>('group-description')), 'Beach week');
      await tester.tap(find.byKey(const ValueKey<String>('group-continue')));
      await tester.pumpAndSettle();

      // Nothing exists yet; only connections are offered.
      expect(app.circles.circles.where((Circle c) => c.name == 'Trip'), isEmpty);
      expect(find.byKey(const ValueKey<String>('pick-bia')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('pick-caio')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('pick-stranger')), findsNothing, reason: 'only connections');
      expect(find.byKey(const ValueKey<String>('group-create')), findsNothing, reason: 'nobody picked yet');

      await tester.tap(find.byKey(const ValueKey<String>('pick-bia')));
      await tester.pumpAndSettle();
      expect(find.text('Create with 1 member'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('group-create')));
      await tester.pumpAndSettle();

      final Circle trip = app.circles.circles.singleWhere((Circle c) => c.name == 'Trip');
      expect(trip.description, 'Beach week');
      expect(app.circles.membersOf(trip.id).map((CircleMember m) => m.uid).toSet(), <String>{'owner', 'bia'});
      expect(find.byKey(const ValueKey<String>('groups-create')), findsOneWidget, reason: 'back on the groups page');
      app.dispose();
    });

    testWidgets('a group can be created without members and filled in later', (WidgetTester tester) async {
      final MemoryBackends mem = backends();
      final AppServices app = await pumpApp(tester, mem);
      mem.connections.connect(_user('owner', 'Ana'), _user('bia', 'Bia'));

      await tester.tap(find.byKey(const ValueKey<String>('groups-create')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey<String>('group-name')), 'Solo');
      await tester.tap(find.byKey(const ValueKey<String>('group-continue')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('group-create-alone')));
      await tester.pumpAndSettle();

      final Circle solo = app.circles.circles.singleWhere((Circle c) => c.name == 'Solo');
      expect(app.circles.membersOf(solo.id).map((CircleMember m) => m.uid), <String>['owner']);
      expect(find.byKey(const ValueKey<String>('groups-create')), findsOneWidget);
      app.dispose();
    });

    testWidgets('people who only stand in on the map are not counted as group members', (WidgetTester tester) async {
      final MemoryBackends mem = backends();
      final AppServices app = await pumpApp(tester, mem);
      final String id = app.circles.activeCircle!.id;
      // Listed in the group's members, but not in the group itself.
      await tester.runAsync(() async {
        mem.circles.members.put('$id/fake-x', CircleMember(uid: 'fake-x', circleId: id, firstName: 'Stand', lastName: 'In', joinedAt: DateTime.now()));
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await tester.pumpAndSettle();
      expect(app.circles.membersOf(id).map((CircleMember m) => m.uid), contains('fake-x'));
      expect(app.circles.groupMembersOf(id).map((CircleMember m) => m.uid), <String>['owner']);
      expect(find.text('1 member'), findsOneWidget);
      app.dispose();
    });

    testWidgets('adding people lists only connections and adds them to the group', (WidgetTester tester) async {
      final MemoryBackends mem = backends();
      final AppServices app = await pumpApp(tester, mem);
      final String id = app.circles.activeCircle!.id;
      mem.connections.connect(_user('owner', 'Ana'), _user('bia', 'Bia'));

      await tester.tap(find.byKey(ValueKey<String>('group-add-$id')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('connection-bia')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('connection-stranger')), findsNothing);

      await tester.tap(find.byKey(const ValueKey<String>('add-bia')));
      await tester.pumpAndSettle();
      expect(app.circles.membersOf(id).map((CircleMember m) => m.uid), contains('bia'));
      expect(find.text('Already in the group'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('add-bia')), findsNothing);
      app.dispose();
    });

    testWidgets('without connections nobody can be added, and it says why', (WidgetTester tester) async {
      final AppServices app = await pumpApp(tester, backends());
      final String id = app.circles.activeCircle!.id;

      await tester.tap(find.byKey(ValueKey<String>('group-add-$id')));
      await tester.pumpAndSettle();
      expect(find.text('No connections yet'), findsOneWidget);
      expect(find.byType(ListTile), findsNothing);
      app.dispose();
    });

    testWidgets('any member removes another from the Remove member screen', (WidgetTester tester) async {
      final MemoryBackends mem = backends();
      final AppServices app = await pumpApp(tester, mem);
      final Circle g = app.circles.activeCircle!;
      await tester.runAsync(() async {
        for (final String uid in <String>['b', 'c']) {
          final AppUser other = _user(uid, uid.toUpperCase());
          mem.connections.connect(_user('owner', 'Ana'), other);
          await mem.circles.addMember(g.id, adder: _user('owner', 'Ana'), person: ConnectionProfile.of(other));
        }
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(ValueKey<String>('group-${g.id}')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('group-remove-members')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('group-remove-members')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('remove-b')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('remove-owner')), findsNothing, reason: 'the person leaves with "Leave group"');
      await tester.tap(find.byKey(const ValueKey<String>('remove-c')));
      await tester.pumpAndSettle();
      // The dialog's own "Remove" button, the last one on screen.
      await tester.tap(find.text('Remove').last);
      await tester.pumpAndSettle();

      expect(app.circles.membersOf(g.id).map((CircleMember m) => m.uid), isNot(contains('c')));
      expect(find.byKey(const ValueKey<String>('remove-c')), findsNothing);
      app.dispose();
    });

    testWidgets('alone in the group there is nobody to remove', (WidgetTester tester) async {
      final AppServices app = await pumpApp(tester, backends());
      final String id = app.circles.activeCircle!.id;
      await tester.tap(find.byKey(ValueKey<String>('group-$id')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('group-remove-members')));
      await tester.pumpAndSettle();
      expect(find.text('No one else in the group'), findsOneWidget);
      app.dispose();
    });
  });
}
