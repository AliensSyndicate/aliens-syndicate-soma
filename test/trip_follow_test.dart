import 'package:bruci/app/app_services.dart';
import 'package:bruci/app/bruci_app.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/errors/app_exception.dart';
import 'package:bruci/core/l10n/generated/app_localizations.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/core/navigation/app_routes.dart';
import 'package:bruci/data/models/app_settings.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/data/models/group.dart';
import 'package:bruci/data/models/group_member.dart';
import 'package:bruci/domain/follow/trip_follow.dart';
import 'package:bruci/domain/plus/group_subscription.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 30));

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
  mem.groups.seedMember(GroupMember(
    uid: 'bia', groupId: g.id, firstName: 'Bia', lastName: 'T', sharingLocation: true, joinedAt: now,
  ));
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

void main() {
  test('asking to follow is pending until the other person accepts, and either side can end it', () async {
    final (AppServices app, MemoryBackends mem, Group g) = await _ready();
    await app.follow.request('bia');
    await _settle();
    final TripFollow asked = app.follow.mineFor('bia')!;
    expect(asked.isPending, isTrue);
    expect(asked.isGranted(DateTime.now()), isFalse, reason: 'nothing is granted before the answer');

    // Bia asks to follow me; only my answer grants it, and only for a limited time.
    await mem.follows.request(g.id, 'bia', 'owner');
    await _settle();
    expect(app.follow.incoming.single.followerUid, 'bia');
    expect(app.follow.granted, isEmpty);
    await app.follow.accept(app.follow.incoming.single, duration: const Duration(days: 3));
    await _settle();
    expect(app.follow.granted.single.followerUid, 'bia');
    final DateTime until = app.follow.granted.single.expiresAt!;
    expect(until.difference(DateTime.now()), lessThanOrEqualTo(TripFollow.maxDuration), reason: 'capped at 12 h');

    await app.follow.end(app.follow.granted.single);
    await _settle();
    expect(app.follow.granted, isEmpty);
    expect(app.follow.incoming, isEmpty);
    await app.follow.end(app.follow.mineFor('bia')!);
    await _settle();
    expect(app.follow.mineFor('bia'), isNull);
    app.dispose();
  });

  test('a common group cannot be followed in, and nobody follows themselves', () async {
    final (AppServices app, _, _) = await _ready(plus: false);
    await expectLater(app.follow.request('bia'), throwsA(isA<AppException>()));
    final (AppServices plusApp, _, _) = await _ready();
    await expectLater(plusApp.follow.request('owner'), throwsA(isA<AppException>()));
    app.dispose();
    plusApp.dispose();
  });

  testWidgets('the screen shows a request, accepts it and then lets me stop it', (WidgetTester tester) async {
    const MethodChannel paths = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(paths, (MethodCall call) async => '/tmp');
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(paths, null));
    await tester.binding.setSurfaceSize(const Size(1500, 2800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    late AppServices app;
    await tester.runAsync(() async {
      final (AppServices a, MemoryBackends mem, Group g) = await _ready();
      app = a;
      await mem.follows.request(g.id, 'bia', 'owner');
      await _settle();
    });
    await tester.pumpWidget(BruciApp(services: app));
    await tester.pump(const Duration(milliseconds: 500));
    app.navigatorKey.currentState!.pushNamed(AppRoutes.trip);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('follow-incoming-bia')), findsOneWidget);
    await tester.runAsync(() async {
      await app.follow.accept(app.follow.incoming.single);
      await _settle();
    });
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('follow-granted-bia')), findsOneWidget);
    await tester.runAsync(() async {
      await app.follow.end(app.follow.granted.single);
      await _settle();
    });
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('follow-granted-bia')), findsNothing);
    app.dispose();
  });
}
