import 'package:bruci/app/app_services.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/errors/app_exception.dart';
import 'package:bruci/core/l10n/generated/app_localizations.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/core/utils/geo.dart';
import 'package:bruci/data/models/app_settings.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/data/models/group.dart';
import 'package:bruci/data/models/group_event.dart';
import 'package:bruci/data/models/connection_profile.dart';
import 'package:bruci/data/models/place.dart';
import 'package:bruci/domain/plus/group_subscription.dart';
import 'package:bruci/features/session/session_controller.dart';
import 'package:bruci/services/location/location_source.dart';
import 'package:bruci/services/platform/sharing_tile.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 20));

AppServices _services(MemoryBackends mem, {SharingTile tile = const NoopSharingTile()}) => AppServices(
      mem.toBackends(),
      alertTexts: () => LocalizedAlertTexts(lookupAppLocalizations(const Locale('en'))),
      sharingTile: tile,
    );

/// Stands in for the Android Quick Settings tile.
class _FakeTile implements SharingTile {
  bool? published;
  bool? pending;
  VoidCallback? _request;

  @override
  set onRequest(VoidCallback? callback) => _request = callback;

  @override
  Future<void> publish({required bool sharing}) async => published = sharing;

  @override
  Future<bool?> takePending() async {
    final bool? wanted = pending;
    pending = null;
    return wanted;
  }

  /// Simulates a tap on the tile while the app is running.
  void tap(bool wanted) {
    pending = wanted;
    _request?.call();
  }
}

void main() {
  test('sign in, profile, create group, then only a connection can be added', () async {
    final MemoryBackends mem = MemoryBackends(
      settings: const AppSettings(permissionsPrimerSeen: true),
    );
    mem.auth.nextSession = const AuthSession(uid: 'owner', provider: AuthProvider.google, displayName: 'Ana Silva');
    final AppServices app = _services(mem)..start();
    await _settle();
    expect(app.session.stage, SessionStage.signedOut);

    await app.session.signInWithGoogle();
    await _settle();
    expect(app.session.stage, SessionStage.profile);
    expect(app.session.suggestedName, ('Ana', 'Silva'));

    await app.session.saveProfile(firstName: 'Ana', lastName: 'Silva');
    await _settle();
    expect(app.session.stage, SessionStage.ready);

    final Group group = await app.groups.createGroup('Family');
    await _settle();
    expect(app.session.stage, SessionStage.ready);

    final DateTime now = DateTime.now();
    final AppUser guest = AppUser(
      uid: 'guest',
      firstName: 'Bia',
      lastName: 'Silva',
      email: 'bia@example.com',
      createdAt: now,
      updatedAt: now,
    );
    final AppUser me = app.session.user!;
    final ConnectionProfile bia = ConnectionProfile.of(guest);

    // Nobody can be added without being connected first.
    await expectLater(
      app.groups.addMember(group.id, bia),
      throwsA(isA<AppException>().having((AppException e) => e.code, 'code', AppErrorCode.notConnected)),
    );
    expect(app.groups.members.map((m) => m.uid), <String>['owner']);

    mem.connections.connect(me, guest);
    await _settle();
    expect(await app.groups.watchConnections().first, hasLength(1));
    await app.groups.addMember(group.id, bia);
    await _settle();
    expect(app.groups.members.map((m) => m.uid), containsAll(<String>['owner', 'guest']));
    expect(app.groups.members.first.uid, 'owner', reason: 'the signed-in person is listed first');
    expect(
      app.groups.members.firstWhere((m) => m.uid == 'guest').sharingLocation,
      isFalse,
      reason: 'someone added by another person shares nothing until they choose to',
    );
    await expectLater(
      app.groups.addMember(group.id, bia),
      throwsA(isA<AppException>().having((AppException e) => e.code, 'code', AppErrorCode.alreadyMember)),
    );
    app.dispose();
  });

  test('tracker publishes location and raises arrival and departure events', () async {
    final MemoryBackends mem = MemoryBackends(
      session: const AuthSession(uid: 'owner', provider: AuthProvider.google),
      settings: const AppSettings(permissionsPrimerSeen: true),
    );
    final AppServices app = await _readyApp(mem);
    const GeoCoordinate start = GeoCoordinate(40.0, -3.7);
    final Place place = await app.groups.savePlace(
      name: 'Work',
      center: start.offset(1000, 0),
      radiusMeters: 150,
      shareWith: <String>{app.groups.activeGroup!.id},
    );
    await _settle();

    final DateTime t = DateTime.now();
    Future<void> fix(GeoCoordinate c, int s) async {
      await app.tracker.handleFix(LocationFix(
        coordinate: c,
        accuracyMeters: 10,
        speedMps: 1,
        headingDegrees: 0,
        timestamp: t.add(Duration(seconds: s)),
      ));
      await _settle();
    }

    await fix(start, 0);
    expect(app.groups.me?.location?.coordinate, start);
    expect(app.groups.me?.location?.batteryLevel, 80);
    await fix(start.offset(1000, 0), 60);
    expect(app.groups.me?.location?.placeName, 'Work');
    await fix(start, 120);
    final List<GroupEventType> types = mem.events.events.values.map((GroupEvent e) => e.type).toList();
    expect(types, containsAllInOrder(<GroupEventType>[GroupEventType.arrival, GroupEventType.departure]));
    expect(mem.events.events.values.first.placeId, place.id);
    // History is a Plus feature: a common group records none of it.
    expect(mem.history.points.values, isEmpty);

    final DateTime now = DateTime.now();
    mem.subscriptions.grant(GroupSubscription(
      groupId: app.groups.activeGroup!.id,
      ownerUid: 'owner',
      maxMembers: 10,
      paidThrough: now.add(const Duration(days: 20)),
      activeUntil: now.add(const Duration(days: 27)),
      deleteAfter: now.add(const Duration(days: 34)),
    ));
    await _settle();
    expect(app.groups.isPlusActive(app.groups.activeGroup!.id), isTrue);
    await fix(start.offset(1000, 0), 180);
    expect(mem.history.points.values, isNotEmpty, reason: 'once Plus is active the trail is kept');
    app.dispose();
  });

  test('turning sharing off hides the location from the group', () async {
    final MemoryBackends mem = MemoryBackends(
      session: const AuthSession(uid: 'owner', provider: AuthProvider.google),
      settings: const AppSettings(permissionsPrimerSeen: true),
    );
    final AppServices app = await _readyApp(mem);
    final String groupId = app.groups.activeGroup!.id;
    await app.groups.setLocationSharing(groupId, enabled: false);
    await _settle();
    expect(app.groups.sharingIn(groupId), isFalse);
    expect(app.groups.me?.location, isNull);
    app.dispose();
  });

  test('master switch and the Quick Settings tile turn sharing off and on everywhere', () async {
    final MemoryBackends mem = MemoryBackends(
      session: const AuthSession(uid: 'owner', provider: AuthProvider.google),
      settings: const AppSettings(permissionsPrimerSeen: true),
    );
    final _FakeTile tile = _FakeTile();
    final AppServices app = await _readyApp(mem, tile: tile);
    final String groupId = app.groups.activeGroup!.id;
    await _settle();
    expect(app.groups.sharingAnywhere, isTrue);
    expect(tile.published, isTrue);

    await app.groups.setSharingEverywhere(false);
    await _settle();
    expect(app.groups.sharingIn(groupId), isFalse);
    expect(app.groups.sharingAnywhere, isFalse);
    expect(tile.published, isFalse);

    tile.tap(true);
    await _settle();
    expect(app.groups.sharingIn(groupId), isTrue);
    expect(tile.published, isTrue);

    tile.tap(false);
    await _settle();
    expect(app.groups.sharingAnywhere, isFalse);
    app.dispose();
  });

  test('expired session signs the person out with a notice', () async {
    final MemoryBackends mem = MemoryBackends(
      session: const AuthSession(uid: 'owner', provider: AuthProvider.google),
      settings: const AppSettings(permissionsPrimerSeen: true),
    );
    final AppServices app = await _readyApp(mem);
    mem.auth.expire();
    await _settle();
    expect(app.session.showExpiredNotice, isTrue);
    expect(app.session.stage, SessionStage.signedOut);
    app.dispose();
  });
}

Future<AppServices> _readyApp(MemoryBackends mem, {SharingTile tile = const NoopSharingTile()}) async {
  final DateTime now = DateTime.now();
  await mem.users.saveUser(AppUser(
    uid: 'owner',
    firstName: 'Ana',
    lastName: 'Silva',
    email: 'ana@example.com',
    createdAt: now,
    updatedAt: now,
  ));
  final AppServices app = _services(mem, tile: tile)..start();
  await _settle();
  await app.groups.createGroup('Family');
  await _settle();
  expect(app.session.stage, SessionStage.ready);
  return app;
}
