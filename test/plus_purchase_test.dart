import 'dart:async';

import 'package:bruci/app/app_services.dart';
import 'package:bruci/app/bruci_app.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/errors/app_exception.dart';
import 'package:bruci/core/l10n/generated/app_localizations.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/data/memory/memory_subscription_repository.dart';
import 'package:bruci/data/models/app_settings.dart';
import 'package:bruci/data/repositories/subscription_repository.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/data/models/group.dart';
import 'package:bruci/data/models/group_invite.dart';
import 'package:bruci/data/models/group_member.dart';
import 'package:bruci/domain/plus/group_subscription.dart';
import 'package:bruci/domain/plus/plus_plans.dart';
import 'package:bruci/features/plus/plus_controller.dart';
import 'package:bruci/shared/widgets/app_switch.dart';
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

GroupSubscription _sub(String groupId, {String owner = 'owner', int max = 5}) {
  final DateTime now = DateTime.now();
  return GroupSubscription(
    groupId: groupId,
    ownerUid: owner,
    maxMembers: max,
    paidThrough: now.add(const Duration(days: 20)),
    activeUntil: now.add(const Duration(days: 27)),
    deleteAfter: now.add(const Duration(days: 34)),
  );
}

/// Adds [n] extra people to the group (as members, nothing shared).
void _fill(MemoryBackends mem, String groupId, int n) {
  for (int i = 0; i < n; i++) {
    mem.groups.seedMember(
      GroupMember(uid: 'p$i', groupId: groupId, firstName: 'P$i', lastName: 'T', sharingLocation: false, joinedAt: DateTime.now()),
    );
  }
}

void main() {
  Future<(AppServices, MemoryBackends, Group)> setup() async {
    final MemoryBackends mem = MemoryBackends(
      session: const AuthSession(uid: 'owner', provider: AuthProvider.google),
      settings: const AppSettings(permissionsPrimerSeen: true),
    );
    for (final String u in <String>['owner', 'eve', 'fox']) {
      await mem.users.saveUser(_user(u, u));
    }
    final AppServices app = AppServices(
      mem.toBackends(),
      alertTexts: () => LocalizedAlertTexts(lookupAppLocalizations(const Locale('en'))),
    )..start();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    final Group g = await app.groups.createGroup('Family');
    return (app, mem, g);
  }

  group('tiers and permissions (pure rules)', () {
    test('only tiers that fit the current members and exceed the current plan are offered', () async {
      final (AppServices app, MemoryBackends mem, Group g) = await setup();
      _fill(mem, g.id, 7); // 8 members
      final Group big = mem.groups.groups[g.id]!;
      expect(PlusController.choicesFor(big, null).map((PlusTier t) => t.maxMembers), <int>[10, 20, 50, 100]);
      expect(PlusController.choicesFor(big, _sub(g.id, max: 10)).map((PlusTier t) => t.maxMembers), <int>[20, 50, 100]);
      expect(PlusController.choicesFor(big, _sub(g.id, max: 100)), isEmpty);
      app.dispose();
    });

    test('capacity and admin: common groups 51 and everyone; Plus the tier and only the payer', () {
      expect(PlusController.capacityOf(null), Group.maxMembers);
      expect(PlusController.capacityOf(_sub('g', max: 10)), 10);
      expect(PlusController.canManage(null, 'anyone'), isTrue);
      expect(PlusController.canManage(_sub('g'), 'owner'), isTrue);
      expect(PlusController.canManage(_sub('g'), 'eve'), isFalse);
    });

    test('product ids follow the pattern the server reads', () {
      expect(PlusPlans.tiers.map((PlusTier t) => t.productId), <String>[
        'bruci_plus_5', 'bruci_plus_10', 'bruci_plus_20', 'bruci_plus_50', 'bruci_plus_100',
      ]);
    });
  });

  group('buying', () {
    test('the purchase turns the group into Plus once the server confirms', () async {
      final (AppServices app, MemoryBackends mem, Group g) = await setup();
      expect(mem.subscriptions[g.id], isNull);
      final PlusPurchaseResult r = await app.plus.buy(groupId: g.id, tier: PlusPlans.tiers[1]);
      expect(r, PlusPurchaseResult.confirmed);
      expect(mem.billing.log, <String>['buy:bruci_plus_10:${g.id}']);
      final GroupSubscription s = mem.subscriptions[g.id]!;
      expect((s.maxMembers, s.ownerUid), (10, 'owner'));
      app.dispose();
    });

    test('cancelling the store dialog changes nothing; a failure is reported', () async {
      final (AppServices app, MemoryBackends mem, Group g) = await setup();
      mem.billing.nextResult = 'cancel';
      expect(await app.plus.buy(groupId: g.id, tier: PlusPlans.tiers[0]), PlusPurchaseResult.cancelled);
      mem.billing.nextResult = 'error';
      await expectLater(app.plus.buy(groupId: g.id, tier: PlusPlans.tiers[0]), _code(AppErrorCode.purchaseFailed));
      expect(mem.subscriptions[g.id], isNull);
      app.dispose();
    });

    test('an upgrade tells the store which plan it replaces', () async {
      final (AppServices app, MemoryBackends mem, Group g) = await setup();
      await app.plus.buy(groupId: g.id, tier: PlusPlans.tiers[0]);
      await app.plus.buy(groupId: g.id, tier: PlusPlans.tiers[1], current: mem.subscriptions[g.id]);
      expect(mem.billing.log.last, 'buy:bruci_plus_10:${g.id}:from5');
      expect(mem.subscriptions[g.id]!.maxMembers, 10);
      app.dispose();
    });

    test('if the server is slow the app says "pending" instead of failing', () async {
      final (AppServices app, MemoryBackends mem, Group g) = await setup();
      final PlusController slow = PlusController(
        subscriptions: _SilentSubscriptions(mem.subscriptions),
        billing: mem.billing,
        uid: () => 'owner',
        confirmTimeout: const Duration(milliseconds: 50),
      );
      expect(await slow.buy(groupId: g.id, tier: PlusPlans.tiers[0]), PlusPurchaseResult.pending);
      app.dispose();
    });
  });

  group('Plus group rules in the app (same as the server)', () {
    test('only the payer makes links, and a link joins straight away', () async {
      final (AppServices app, MemoryBackends mem, Group g) = await setup();
      await app.plus.buy(groupId: g.id, tier: PlusPlans.tiers[2]);
      final CreatedInvite c = await app.groups.createInvite(g.id);

      mem.invites.actAs = 'eve';
      expect((await mem.invites.preview(c.token)).autoJoin, isTrue);
      expect(await mem.invites.requestJoin(c.token), JoinRequestStatus.approved);
      expect(mem.groups.groups[g.id]!.hasMember('eve'), isTrue);

      await expectLater(mem.invites.createInvite(g.id), _code(AppErrorCode.notGroupAdmin));
      app.dispose();
    });

    test('a full Plus group refuses the link until the payer upgrades', () async {
      final (AppServices app, MemoryBackends mem, Group g) = await setup();
      _fill(mem, g.id, 4); // 5 members
      await app.plus.buy(groupId: g.id, tier: PlusPlans.tiers[0]);
      final CreatedInvite c = await app.groups.createInvite(g.id);
      mem.invites.actAs = 'eve';
      await expectLater(mem.invites.requestJoin(c.token), _code(AppErrorCode.groupFull));

      mem.invites.actAs = null;
      await app.plus.buy(groupId: g.id, tier: PlusPlans.tiers[1], current: mem.subscriptions[g.id]);
      mem.invites.actAs = 'eve';
      expect(await mem.invites.requestJoin(c.token), JoinRequestStatus.approved);
      app.dispose();
    });

    test('a common group still needs approval from any member', () async {
      final (AppServices app, MemoryBackends mem, Group g) = await setup();
      final CreatedInvite c = await app.groups.createInvite(g.id);
      mem.invites.actAs = 'eve';
      expect(await mem.invites.requestJoin(c.token), JoinRequestStatus.pending);
      expect(mem.groups.groups[g.id]!.hasMember('eve'), isFalse);
      app.dispose();
    });
  });

  group('screens', () {
    Future<(AppServices, MemoryBackends, Group)> pumpApp(WidgetTester tester, {void Function(MemoryBackends, Group)? before}) async {
      await tester.binding.setSurfaceSize(const Size(1500, 2800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      late AppServices app;
      late MemoryBackends mem;
      late Group group;
      await tester.runAsync(() async {
        final (AppServices a, MemoryBackends m, Group g) = await setup();
        app = a;
        mem = m;
        group = g;
        before?.call(m, g);
      });
      await tester.pumpWidget(BruciApp(services: app));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byKey(const ValueKey<String>('nav-groups')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey<String>('group-${group.id}')));
      await tester.pumpAndSettle();
      return (app, mem, group);
    }

    testWidgets('a common group offers "make Plus"; picking a plan buys it and the page shows it', (WidgetTester tester) async {
      final (AppServices app, MemoryBackends mem, Group g) = await pumpApp(tester);
      await tester.ensureVisible(find.byKey(const ValueKey<String>('group-make-plus')));
      await tester.tap(find.byKey(const ValueKey<String>('group-make-plus')));
      await tester.pumpAndSettle();
      // a one-person group fits every plan; the store's price is what is shown
      expect(find.byKey(const ValueKey<String>('plus-tier-5')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('plus-tier-100')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('plus-tier-10')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('plus-subscribe')));
      await tester.pumpAndSettle();

      expect(mem.billing.log.single, 'buy:bruci_plus_10:${g.id}');
      expect(find.byKey(const ValueKey<String>('plus-summary')), findsOneWidget);
      expect(find.textContaining('Up to 10 people'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('group-make-plus')), findsNothing);
      app.dispose();
    });

    testWidgets('without store keys there is nothing to buy, and no "make Plus"', (WidgetTester tester) async {
      final (AppServices app, MemoryBackends mem, Group g) = await pumpApp(
        tester,
        before: (MemoryBackends m, Group g) => m.billing.isAvailable = false,
      );
      expect(find.byKey(const ValueKey<String>('group-make-plus')), findsNothing);
      expect(mem.billing.log, isEmpty);
      expect(g.id, isNotEmpty);
      app.dispose();
    });

    testWidgets('in a Plus group the payer sees the controls; a full group opens the upgrade sheet', (WidgetTester tester) async {
      final (AppServices app, MemoryBackends mem, Group g) = await pumpApp(
        tester,
        before: (MemoryBackends m, Group g) {
          _fill(m, g.id, 4);
          m.subscriptions.grant(_sub(g.id, max: 5));
        },
      );
      expect(find.byKey(const ValueKey<String>('group-add-people')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('group-manage-plus')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey<String>('group-add-people')));
      await tester.tap(find.byKey(const ValueKey<String>('group-add-people')));
      await tester.pumpAndSettle();
      // 5 of 5: the button stays active and offers only larger plans
      expect(find.byKey(const ValueKey<String>('plus-tier-5')), findsNothing);
      expect(find.byKey(const ValueKey<String>('plus-tier-10')), findsOneWidget);
      app.dispose();
    });

    testWidgets('someone who is not the payer cannot add, remove or invite, and is told who can', (WidgetTester tester) async {
      final (AppServices app, MemoryBackends mem, Group g) = await pumpApp(
        tester,
        before: (MemoryBackends m, Group g) => m.subscriptions.grant(_sub(g.id, owner: 'eve', max: 10)),
      );
      for (final String k in <String>['group-add-people', 'group-invite-link', 'group-remove-members', 'group-upgrade-plus', 'group-manage-plus']) {
        expect(find.byKey(ValueKey<String>(k)), findsNothing, reason: k);
      }
      expect(find.byKey(const ValueKey<String>('plus-summary')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('group-leave')), findsOneWidget, reason: 'anyone can still leave');
      app.dispose();
    });

    testWidgets('the payer leaving is warned that the group ends', (WidgetTester tester) async {
      final (AppServices app, MemoryBackends mem, Group g) = await pumpApp(
        tester,
        before: (MemoryBackends m, Group g) => m.subscriptions.grant(_sub(g.id, max: 10)),
      );
      expect(find.byKey(const ValueKey<String>('group-schedule')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('group-trip')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey<String>('group-leave')));
      await tester.tap(find.byKey(const ValueKey<String>('group-leave')));
      await tester.pumpAndSettle();
      expect(find.textContaining('this Plus group ends'), findsOneWidget);
      expect(find.textContaining('does NOT cancel your subscription'), findsOneWidget);
      app.dispose();
    });

    testWidgets('creating a Plus group asks for a plan and buys it after the group exists', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1500, 2800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      late AppServices app;
      late MemoryBackends mem;
      await tester.runAsync(() async {
        final (AppServices a, MemoryBackends m, Group _) = await setup();
        app = a;
        mem = m;
      });
      await tester.pumpWidget(BruciApp(services: app));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byKey(const ValueKey<String>('nav-groups')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('groups-create')));
      await tester.pumpAndSettle();

      await tester.tap(find.descendant(
        of: find.byKey(const ValueKey<String>('group-plus-switch')),
        matching: find.byType(AppSwitch),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Family group'), findsOneWidget, reason: 'suggested name');
      await tester.tap(find.byKey(const ValueKey<String>('group-plus-tier-20')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('group-continue')));
      await tester.pumpAndSettle();
      // no connections: create without members
      await tester.tap(find.byKey(const ValueKey<String>('group-create-alone')));
      await tester.pumpAndSettle();
      final List<GroupSubscription> owned = (await tester.runAsync(
        () => mem.subscriptions.watchOwned('owner').first,
      ))!;
      expect(owned.single.maxMembers, 20);
      expect(mem.billing.log.single, startsWith('buy:bruci_plus_20:'));
      app.dispose();
    });
  });
}

/// A subscription feed that never delivers: the webhook has not arrived yet.
class _SilentSubscriptions implements SubscriptionRepository {
  _SilentSubscriptions(this._real);
  final MemorySubscriptionRepository _real;

  @override
  Stream<GroupSubscription?> watchForGroup(String groupId) =>
      StreamController<GroupSubscription?>().stream;

  @override
  Stream<List<GroupSubscription>> watchOwned(String uid) => _real.watchOwned(uid);
}
