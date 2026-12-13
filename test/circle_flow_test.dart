import 'package:bruci/app/app_services.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/errors/app_exception.dart';
import 'package:bruci/core/l10n/generated/app_localizations.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/core/utils/geo.dart';
import 'package:bruci/data/models/app_settings.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/data/models/circle.dart';
import 'package:bruci/data/models/circle_event.dart';
import 'package:bruci/data/models/member_role.dart';
import 'package:bruci/data/models/place.dart';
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
  test('sign in, profile, create circle, then a second person joins with the code', () async {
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
    expect(app.session.stage, SessionStage.circle);

    final Circle circle = await app.circles.createCircle('Family', MemberRole.mom);
    await _settle();
    expect(app.session.stage, SessionStage.ready);
    expect(app.circles.isAdmin, isTrue);

    final DateTime now = DateTime.now();
    final AppUser guest = AppUser(
      uid: 'guest',
      firstName: 'Bia',
      lastName: 'Silva',
      email: 'bia@example.com',
      createdAt: now,
      updatedAt: now,
    );
    await expectLater(
      mem.circles.joinWithCode(code: 'ZZZZZZ', user: guest, role: MemberRole.daughter),
      throwsA(isA<AppException>().having((AppException e) => e.code, 'code', AppErrorCode.invalidInviteCode)),
    );
    await mem.circles.joinWithCode(code: circle.inviteCode.toLowerCase(), user: guest, role: MemberRole.daughter);
    await _settle();
    expect(app.circles.members.map((m) => m.uid), containsAll(<String>['owner', 'guest']));
    expect(app.circles.members.first.uid, 'owner', reason: 'the signed-in person is listed first');
    await expectLater(
      mem.circles.joinWithCode(code: circle.inviteCode, user: guest, role: MemberRole.daughter),
      throwsA(isA<AppException>().having((AppException e) => e.code, 'code', AppErrorCode.alreadyMember)),
    );
    app.dispose();
  });

  test('free plan allows alerts for two places only', () async {
    final AppServices app = await _readyApp(MemoryBackends(
      session: const AuthSession(uid: 'owner', provider: AuthProvider.apple),
      settings: const AppSettings(permissionsPrimerSeen: true),
    ));
    final List<Place> places = <Place>[];
    for (int i = 0; i < 3; i++) {
      places.add(await app.circles.savePlace(
        name: 'P$i',
        center: GeoCoordinate(10, 10 + i / 100),
        radiusMeters: 100,
      ));
      await _settle();
    }
    await app.circles.setAlert(places[0].id, 'other', onArrive: true);
    await app.circles.setAlert(places[1].id, 'other', onArrive: true);
    await _settle();
    expect(
      () => app.circles.setAlert(places[2].id, 'other', onArrive: true),
      throwsA(isA<AppException>().having((AppException e) => e.code, 'code', AppErrorCode.placeAlertLimitReached)),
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
    final Place place = await app.circles.savePlace(name: 'Work', center: start.offset(1000, 0), radiusMeters: 150);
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
    expect(app.circles.me?.location?.coordinate, start);
    expect(app.circles.me?.location?.batteryLevel, 80);
    await fix(start.offset(1000, 0), 60);
    expect(app.circles.me?.location?.placeName, 'Work');
    await fix(start, 120);
    final List<CircleEventType> types = mem.events.events.values.map((CircleEvent e) => e.type).toList();
    expect(types, containsAllInOrder(<CircleEventType>[CircleEventType.arrival, CircleEventType.departure]));
    expect(mem.events.events.values.first.placeId, place.id);
    expect(mem.history.points.values, isNotEmpty);
    app.dispose();
  });

  test('turning sharing off hides the location from the circle', () async {
    final MemoryBackends mem = MemoryBackends(
      session: const AuthSession(uid: 'owner', provider: AuthProvider.google),
      settings: const AppSettings(permissionsPrimerSeen: true),
    );
    final AppServices app = await _readyApp(mem);
    final String circleId = app.circles.activeCircle!.id;
    await app.circles.setLocationSharing(circleId, enabled: false);
    await _settle();
    expect(app.circles.sharingIn(circleId), isFalse);
    expect(app.circles.me?.location, isNull);
    app.dispose();
  });

  test('master switch and the Quick Settings tile turn sharing off and on everywhere', () async {
    final MemoryBackends mem = MemoryBackends(
      session: const AuthSession(uid: 'owner', provider: AuthProvider.google),
      settings: const AppSettings(permissionsPrimerSeen: true),
    );
    final _FakeTile tile = _FakeTile();
    final AppServices app = await _readyApp(mem, tile: tile);
    final String circleId = app.circles.activeCircle!.id;
    await _settle();
    expect(app.circles.sharingAnywhere, isTrue);
    expect(tile.published, isTrue);

    await app.circles.setSharingEverywhere(false);
    await _settle();
    expect(app.circles.sharingIn(circleId), isFalse);
    expect(app.circles.sharingAnywhere, isFalse);
    expect(tile.published, isFalse);

    tile.tap(true);
    await _settle();
    expect(app.circles.sharingIn(circleId), isTrue);
    expect(tile.published, isTrue);

    tile.tap(false);
    await _settle();
    expect(app.circles.sharingAnywhere, isFalse);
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
  await app.circles.createCircle('Family', MemberRole.mom);
  await _settle();
  expect(app.session.stage, SessionStage.ready);
  return app;
}
