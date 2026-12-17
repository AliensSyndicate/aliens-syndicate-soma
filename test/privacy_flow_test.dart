import 'package:bruci/app/app_services.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/l10n/generated/app_localizations.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/core/utils/geo.dart';
import 'package:bruci/data/models/app_settings.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/data/models/group.dart';
import 'package:bruci/data/models/group_member.dart';
import 'package:bruci/data/models/member_location.dart';
import 'package:bruci/domain/privacy/sharing_level.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _settle([int ms = 30]) =>
    Future<void>.delayed(Duration(milliseconds: ms));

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

MemberLocation _at(GeoCoordinate c) => MemberLocation(
  coordinate: c,
  accuracyMeters: 5,
  speedMps: 3,
  timestamp: DateTime.now(),
  since: DateTime.now(),
  address: 'Rua X, 10',
  placeName: 'Casa',
);

Future<AppServices> _ready(MemoryBackends mem) async {
  await mem.users.saveUser(_user('owner', 'Ana'));
  final AppServices app = AppServices(
    mem.toBackends(),
    alertTexts: () =>
        LocalizedAlertTexts(lookupAppLocalizations(const Locale('en'))),
  )..start();
  await _settle();
  await app.groups.createGroup('Family');
  await _settle();
  return app;
}

void main() {
  const GeoCoordinate home = GeoCoordinate(-23.55052, -46.63331);

  test('each viewer sees exactly the level the owner allowed', () async {
    final MemoryBackends mem = MemoryBackends();
    final Group g = await mem.groups.createGroup(
      name: 'Fam',
      owner: _user('owner', 'Ana'),
    );
    for (final String u in <String>['exact', 'approx', 'none']) {
      mem.groups.seedMember(
        GroupMember(
          uid: u,
          groupId: g.id,
          firstName: u,
          lastName: 'T',
          sharingLocation: true,
          joinedAt: DateTime.now(),
        ),
      );
    }
    await mem.groups.publishLocation(g.id, 'owner', _at(home));
    await mem.privacy.save(
      'owner',
      const SharingPrefs()
          .withLevel('approx', SharingLevel.approximate)
          .withLevel('none', SharingLevel.none),
    );

    Future<GroupMember> seenBy(String viewer) async =>
        (await mem.groups.watchMembers(g.id, viewerUid: viewer).first)
            .firstWhere((GroupMember m) => m.uid == 'owner');

    final GroupMember exact = await seenBy('exact');
    expect(exact.location!.coordinate, home);
    expect(exact.location!.address, 'Rua X, 10');

    final GroupMember approx = await seenBy('approx');
    expect(approx.location, isNotNull);
    expect(approx.location!.coordinate.distanceTo(home), lessThan(800));
    expect(approx.location!.coordinate, isNot(home));
    expect(approx.location!.address, isNull);
    expect(approx.location!.placeName, isNull);

    final GroupMember none = await seenBy('none');
    expect(none.location, isNull);
    expect(none.sharingLocation, isFalse, reason: 'looks like not sharing');

    final GroupMember self = await seenBy('owner');
    expect(self.location!.coordinate, home, reason: 'never degraded for self');
  });

  test('changing the level takes effect for an already open stream', () async {
    final MemoryBackends mem = MemoryBackends();
    final Group g = await mem.groups.createGroup(
      name: 'Fam',
      owner: _user('owner', 'Ana'),
    );
    mem.groups.seedMember(
      GroupMember(
        uid: 'bia',
        groupId: g.id,
        firstName: 'Bia',
        lastName: 'T',
        joinedAt: DateTime.now(),
      ),
    );
    await mem.groups.setLocationSharing(g.id, 'owner', enabled: true);
    await mem.groups.publishLocation(g.id, 'owner', _at(home));
    final List<GroupMember> latest = <GroupMember>[];
    final sub = mem.groups
        .watchMembers(g.id, viewerUid: 'bia')
        .listen((List<GroupMember> l) {
          latest
            ..clear()
            ..addAll(l);
        });
    await _settle();
    GroupMember owner() => latest.firstWhere((GroupMember m) => m.uid == 'owner');
    expect(owner().location!.coordinate, home);
    await mem.privacy.save(
      'owner',
      const SharingPrefs().withLevel('bia', SharingLevel.none),
    );
    await _settle();
    expect(owner().location, isNull);
    await mem.privacy.save('owner', const SharingPrefs());
    await _settle();
    expect(owner().location!.coordinate, home);
    await sub.cancel();
  });

  test('temporary sharing turns everything on, then restores each group', () async {
    final MemoryBackends mem = MemoryBackends(
      session: const AuthSession(uid: 'owner', provider: AuthProvider.google),
      settings: const AppSettings(permissionsPrimerSeen: true),
    );
    final AppServices app = await _ready(mem);
    final String id = app.groups.activeGroup!.id;
    await app.groups.setLocationSharing(id, enabled: false);
    await _settle();
    expect(app.groups.sharingIn(id), isFalse);

    await app.groups.startTemporarySharing(const Duration(milliseconds: 200));
    await _settle();
    expect(app.groups.sharingIn(id), isTrue);
    expect(app.groups.prefs.temporary, isNotNull);

    await _settle(400);
    expect(app.groups.sharingIn(id), isFalse, reason: 'back to what it was');
    expect(app.groups.prefs.temporary, isNull);
    app.dispose();
  });

  test('stopping early restores immediately and keeps groups that were on', () async {
    final MemoryBackends mem = MemoryBackends(
      session: const AuthSession(uid: 'owner', provider: AuthProvider.google),
      settings: const AppSettings(permissionsPrimerSeen: true),
    );
    final AppServices app = await _ready(mem);
    final String id = app.groups.activeGroup!.id;
    expect(app.groups.sharingIn(id), isTrue);
    await app.groups.startTemporarySharing(const Duration(hours: 1));
    await _settle();
    await app.groups.stopTemporarySharing();
    await _settle();
    expect(app.groups.sharingIn(id), isTrue, reason: 'it was on before');
    expect(app.groups.prefs.temporary, isNull);
    app.dispose();
  });

  test('a window that already expired is closed when the app comes back', () async {
    final MemoryBackends mem = MemoryBackends(
      session: const AuthSession(uid: 'owner', provider: AuthProvider.google),
      settings: const AppSettings(permissionsPrimerSeen: true),
    );
    final AppServices app = await _ready(mem);
    final String id = app.groups.activeGroup!.id;
    await app.groups.setLocationSharing(id, enabled: true);
    await mem.privacy.save(
      'owner',
      SharingPrefs(
        temporary: TemporarySharing(
          groupIds: <String>[id],
          until: DateTime.now().subtract(const Duration(minutes: 5)),
          previous: <String, bool>{id: false},
        ),
      ),
    );
    await _settle(80);
    expect(app.groups.prefs.temporary, isNull);
    expect(app.groups.sharingIn(id), isFalse);
    app.dispose();
  });
}
