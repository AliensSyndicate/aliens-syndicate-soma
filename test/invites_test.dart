import 'package:bruci/app/app_services.dart';
import 'package:bruci/app/bruci_app.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/errors/app_exception.dart';
import 'package:bruci/core/l10n/generated/app_localizations.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/data/models/app_settings.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/data/models/group.dart';
import 'package:bruci/data/models/group_invite.dart';
import 'package:bruci/data/memory/memory_invite_repository.dart';
import 'package:bruci/domain/invites/invite_link.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

AppUser _user(String uid, String name) {
  final DateTime now = DateTime.now();
  return AppUser(
    uid: uid,
    firstName: name,
    lastName: 'T',
    email: '$uid@example.com',
    createdAt: now,
    updatedAt: now,
  );
}

Matcher _code(AppErrorCode code) => throwsA(
  isA<AppException>().having((AppException e) => e.code, 'code', code),
);

void main() {
  group('InviteLink', () {
    final String token = MemoryInviteRepository.newToken();

    test('tokens are 43 urlsafe chars and never repeat', () {
      expect(InviteLink.isToken(token), isTrue);
      expect(token.length, 43);
      expect(MemoryInviteRepository.newToken(), isNot(token));
    });

    test('build and parse round-trip, tolerating pasted noise', () {
      final String url = InviteLink.build(token, base: 'https://x.test/');
      expect(url, 'https://x.test/invite/$token');
      expect(InviteLink.parse(url), token);
      expect(InviteLink.parse('  $url \n'), token);
      expect(InviteLink.parse(token), token);
      expect(InviteLink.parse('https://x.test/?invite=$token'), token);
    });

    test('anything else is not an invite', () {
      expect(InviteLink.parse(null), isNull);
      expect(InviteLink.parse(''), isNull);
      expect(InviteLink.parse('https://x.test/invite/curto'), isNull);
      expect(InviteLink.parse('https://x.test/profile/$token'), isNull);
      expect(InviteLink.parse('bruci-user:ABCD1234'), isNull);
    });
  });

  group('invite flow (same rules as the server)', () {
    late MemoryBackends mem;
    late MemoryInviteRepository invites;
    late Group group;
    late DateTime clock;

    setUp(() async {
      clock = DateTime(2026, 1, 1, 10);
      mem = MemoryBackends();
      for (final String u in <String>['ana', 'bia', 'eve']) {
        await mem.users.saveUser(_user(u, u.toUpperCase()));
      }
      invites = MemoryInviteRepository(
        groups: mem.groups,
        users: mem.users,
        uid: () => null,
        clock: () => clock,
      );
      group = await mem.groups.createGroup(name: 'Fam', owner: _user('ana', 'Ana'));
      mem.groups.connections.connect(_user('ana', 'Ana'), _user('bia', 'Bia'));
      await mem.groups.addMember(
        group.id,
        adder: _user('ana', 'Ana'),
        person: (await mem.groups.connections.watchConnections('ana').first).first,
      );
    });

    test('joining needs a member to approve, and joiners share nothing', () async {
      invites.actAs = 'ana';
      final CreatedInvite c = await invites.createInvite(group.id);
      invites.actAs = 'eve';
      final InvitePreview p = await invites.preview(c.token);
      expect(p.groupName, 'Fam');
      expect(p.memberCount, 2);
      await invites.requestJoin(c.token);
      expect(mem.groups.groups[group.id]!.hasMember('eve'), isFalse);

      invites.actAs = 'eve';
      await expectLater(invites.decide(group.id, 'eve', approve: true), _code(AppErrorCode.permissionDenied));
      invites.actAs = 'bia'; // not the one who made the link
      expect((await invites.watchPendingRequests(group.id).first).single.uid, 'eve');
      await invites.decide(group.id, 'eve', approve: true);
      expect(mem.groups.groups[group.id]!.hasMember('eve'), isTrue);
      final member = (await mem.groups.watchMembers(group.id).first).firstWhere((m) => m.uid == 'eve');
      expect(member.sharingLocation, isFalse);
      expect(await invites.watchPendingRequests(group.id).first, isEmpty);
    });

    test('expiry, revocation and made-up tokens are refused', () async {
      invites.actAs = 'ana';
      final CreatedInvite short = await invites.createInvite(group.id, ttl: const Duration(hours: 2));
      final CreatedInvite other = await invites.createInvite(group.id);
      await invites.revokeInvite(group.id, other.inviteId);
      invites.actAs = 'eve';
      await expectLater(invites.preview(other.token), _code(AppErrorCode.inviteRevoked));
      await expectLater(invites.requestJoin(other.token), _code(AppErrorCode.inviteRevoked));
      await expectLater(invites.preview(MemoryInviteRepository.newToken()), _code(AppErrorCode.inviteInvalid));
      clock = clock.add(const Duration(hours: 3));
      await expectLater(invites.preview(short.token), _code(AppErrorCode.inviteExpired));
      await expectLater(invites.requestJoin(short.token), _code(AppErrorCode.inviteExpired));
    });

    test('the stored invite never contains the token itself', () async {
      invites.actAs = 'ana';
      final CreatedInvite c = await invites.createInvite(group.id);
      final List<GroupInvite> list = await invites.watchInvites(group.id).first;
      expect(list.single.id, MemoryInviteRepository.hash(c.token));
      expect(list.single.id, isNot(c.token));
    });

    test('capacity is checked again at approval', () async {
      invites.capacity[group.id] = 3;
      invites.actAs = 'ana';
      final CreatedInvite c = await invites.createInvite(group.id);
      await mem.users.saveUser(_user('fox', 'Fox'));
      invites.actAs = 'eve';
      await invites.requestJoin(c.token);
      invites.actAs = 'fox';
      await invites.requestJoin(c.token);
      invites.actAs = 'ana';
      await invites.decide(group.id, 'eve', approve: true);
      await expectLater(invites.decide(group.id, 'fox', approve: true), _code(AppErrorCode.groupFull));
      invites.capacity[group.id] = 5; // upgrade confirmed
      await invites.decide(group.id, 'fox', approve: true);
      expect(mem.groups.groups[group.id]!.memberIds, containsAll(<String>['eve', 'fox']));
    });

    test('declined people wait; cancelling removes only the own request', () async {
      invites.actAs = 'ana';
      final CreatedInvite c = await invites.createInvite(group.id);
      invites.actAs = 'eve';
      await invites.requestJoin(c.token);
      await invites.cancelRequest(c.token);
      invites.actAs = 'ana';
      expect(await invites.watchPendingRequests(group.id).first, isEmpty);
      invites.actAs = 'eve';
      await invites.requestJoin(c.token);
      invites.actAs = 'bia';
      await invites.decide(group.id, 'eve', approve: false);
      invites.actAs = 'eve';
      await expectLater(invites.requestJoin(c.token), _code(AppErrorCode.requestRejected));
    });

    test('only members create or revoke', () async {
      invites.actAs = 'eve';
      await expectLater(invites.createInvite(group.id), _code(AppErrorCode.permissionDenied));
    });
  });

  group('screens', () {
    Future<(AppServices, MemoryBackends)> pumpApp(WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1500, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final MemoryBackends mem = MemoryBackends(
        session: const AuthSession(uid: 'owner', provider: AuthProvider.google),
        settings: const AppSettings(permissionsPrimerSeen: true),
      );
      await mem.users.saveUser(_user('owner', 'Ana'));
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
      await tester.tap(find.byKey(const ValueKey<String>('nav-groups')));
      await tester.pumpAndSettle();
      return (app, mem);
    }

    testWidgets('a member creates a link, sees it once, and can revoke it', (WidgetTester tester) async {
      final (AppServices app, MemoryBackends mem) = await pumpApp(tester);
      final String id = app.groups.activeGroup!.id;
      await tester.tap(find.byKey(ValueKey<String>('group-$id')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('group-invite-link')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('invite-create')));
      await tester.pumpAndSettle();

      final String shown = tester.widget<SelectableText>(find.byKey(const ValueKey<String>('invite-link'))).data!;
      final String? token = InviteLink.parse(shown);
      expect(token, isNotNull);
      expect(find.byKey(const ValueKey<String>('invite-qr')), findsOneWidget);
      final String inviteId = MemoryInviteRepository.hash(token!);
      expect(find.byKey(ValueKey<String>('invite-revoke-$inviteId')), findsOneWidget);

      await tester.tap(find.byKey(ValueKey<String>('invite-revoke-$inviteId')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('invite-link')), findsNothing);
      expect(
        (await mem.invites.watchInvites(id).first).single.stateAt(DateTime.now()),
        InviteState.revoked,
      );
      app.dispose();
    });

    testWidgets('joining: check the link, ask, wait; a member then approves from the group page', (WidgetTester tester) async {
      final (AppServices app, MemoryBackends mem) = await pumpApp(tester);
      // Someone else's group and link.
      final Group other = await mem.groups.createGroup(name: 'Vizinhos', owner: _user('host', 'Hugo'));
      await mem.users.saveUser(_user('host', 'Hugo'));
      mem.invites.actAs = 'host';
      final CreatedInvite c = await mem.invites.createInvite(other.id);
      mem.invites.actAs = null;

      await tester.tap(find.byKey(const ValueKey<String>('groups-join')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey<String>('join-input')), 'lixo');
      await tester.tap(find.byKey(const ValueKey<String>('join-check')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('join-error')), findsOneWidget);

      await tester.enterText(find.byKey(const ValueKey<String>('join-input')), InviteLink.build(c.token));
      await tester.tap(find.byKey(const ValueKey<String>('join-check')));
      await tester.pumpAndSettle();
      expect(find.text('Vizinhos'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('join-error')), findsNothing);

      await tester.tap(find.byKey(const ValueKey<String>('join-ask')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('join-pending')), findsOneWidget);
      expect(mem.groups.groups[other.id]!.hasMember('owner'), isFalse, reason: 'asking never joins');

      await tester.tap(find.byKey(const ValueKey<String>('join-cancel')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('join-pending')), findsNothing);
      expect(find.byKey(const ValueKey<String>('join-ask')), findsOneWidget);
      app.dispose();
    });

    testWidgets('pending requests show on the group page and any member can approve', (WidgetTester tester) async {
      final (AppServices app, MemoryBackends mem) = await pumpApp(tester);
      final String id = app.groups.activeGroup!.id;
      await mem.users.saveUser(_user('eve', 'Eve'));
      mem.invites.actAs = 'owner';
      final CreatedInvite c = await mem.invites.createInvite(id);
      mem.invites.actAs = 'eve';
      await mem.invites.requestJoin(c.token);
      mem.invites.actAs = null;

      await tester.tap(find.byKey(ValueKey<String>('group-$id')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('join-request-eve')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('approve-eve')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('join-request-eve')), findsNothing);
      expect(mem.groups.groups[id]!.hasMember('eve'), isTrue);
      app.dispose();
    });
  });
}
