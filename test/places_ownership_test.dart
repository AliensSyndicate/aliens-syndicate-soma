import 'dart:typed_data';

import 'package:bruci/app/app_services.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/errors/app_exception.dart';
import 'package:bruci/core/l10n/generated/app_localizations.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/core/utils/geo.dart';
import 'package:bruci/data/models/app_settings.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/data/models/place.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 30));

AppUser _user(String uid) {
  final DateTime now = DateTime.now();
  return AppUser(uid: uid, firstName: uid, lastName: 'T', email: '$uid@x.com', createdAt: now, updatedAt: now);
}

Future<(AppServices, MemoryBackends, String, String)> _ready() async {
  final MemoryBackends mem = MemoryBackends(
    session: const AuthSession(uid: 'owner', provider: AuthProvider.google),
    settings: const AppSettings(permissionsPrimerSeen: true),
  );
  await mem.users.saveUser(_user('owner'));
  final AppServices app = AppServices(
    mem.toBackends(),
    alertTexts: () => LocalizedAlertTexts(lookupAppLocalizations(const Locale('en'))),
  )..start();
  await _settle();
  final String g1 = (await app.groups.createGroup('Family')).id;
  final String g2 = (await app.groups.createGroup('Work')).id;
  await _settle();
  return (app, mem, g1, g2);
}

void main() {
  const GeoCoordinate here = GeoCoordinate(-23.55, -46.63);

  test('a place photo is kept on edits, copied to the group share and can be removed', () async {
    final (AppServices app, MemoryBackends mem, String g1, _) = await _ready();
    final Place p = await app.groups.savePlace(
      name: 'Escola',
      center: here,
      radiusMeters: 100,
      shareWith: <String>{g1},
      photoBytes: Uint8List.fromList(<int>[1, 2, 3]),
    );
    await _settle();
    expect(p.photoUrl, isNotNull);
    expect((await mem.places.watchPlaces(g1).first).single.photoUrl, p.photoUrl);

    final Place renamed = await app.groups.savePlace(
      id: p.id,
      name: 'Escola nova',
      center: here,
      radiusMeters: 100,
    );
    expect(renamed.photoUrl, p.photoUrl, reason: 'editing without touching the photo keeps it');

    final Place cleared = await app.groups.savePlace(
      id: p.id,
      name: 'Escola nova',
      center: here,
      radiusMeters: 100,
      clearPhoto: true,
    );
    await _settle();
    expect(cleared.photoUrl, isNull);
    expect((await mem.places.watchPlaces(g1).first).single.photoUrl, isNull);
    app.dispose();
  });

  test('a new place is private: no group sees it, but I do', () async {
    final (AppServices app, MemoryBackends mem, String g1, _) = await _ready();
    final Place p = await app.groups.savePlace(name: 'Casa', center: here, radiusMeters: 100);
    await _settle();
    expect(p.isPrivate, isTrue);
    expect(app.groups.myPlaces.single.name, 'Casa');
    expect(app.groups.places.single.id, p.id, reason: 'visible to its owner on the map');
    expect(mem.places.shares.values, isEmpty, reason: 'no group copy exists');
    expect(await mem.places.watchPlaces(g1).first, isEmpty);
    app.dispose();
  });

  test('sharing creates a copy per chosen group; unsharing removes it and its alerts', () async {
    final (AppServices app, MemoryBackends mem, String g1, String g2) = await _ready();
    final Place p = await app.groups.savePlace(
      name: 'Escola',
      center: here,
      radiusMeters: 100,
      shareWith: <String>{g1, g2},
    );
    await _settle();
    expect(await mem.places.watchPlaces(g1).first, hasLength(1));
    expect(await mem.places.watchPlaces(g2).first, hasLength(1));
    expect((await mem.places.watchPlaces(g1).first).single.groupId, g1);

    await mem.places.saveAlert(
      app.groups.alertFor(p.id, 'x').copyWith(onArrive: true),
    );
    await app.groups.setPlaceSharing(p.id, <String>{g2});
    await _settle();
    expect(await mem.places.watchPlaces(g1).first, isEmpty);
    expect(await mem.places.watchPlaces(g2).first, hasLength(1));
    expect(app.groups.myPlaces.single.sharedGroupIds, <String>[g2]);

    await app.groups.setPlaceSharing(p.id, <String>{});
    await _settle();
    expect(await mem.places.watchPlaces(g2).first, isEmpty);
    expect(app.groups.myPlaces.single.isPrivate, isTrue);
    app.dispose();
  });

  test('editing updates every shared copy; deleting removes them all', () async {
    final (AppServices app, MemoryBackends mem, String g1, String g2) = await _ready();
    final Place p = await app.groups.savePlace(
      name: 'Casa',
      center: here,
      radiusMeters: 100,
      shareWith: <String>{g1, g2},
    );
    await _settle();
    await app.groups.savePlace(id: p.id, name: 'Casa nova', center: here, radiusMeters: 250);
    await _settle();
    for (final String g in <String>[g1, g2]) {
      final Place copy = (await mem.places.watchPlaces(g).first).single;
      expect(copy.name, 'Casa nova');
      expect(copy.radiusMeters, 250);
    }
    await app.groups.deletePlace(p.id);
    await _settle();
    expect(app.groups.myPlaces, isEmpty);
    expect(mem.places.shares.values, isEmpty);
    app.dispose();
  });

  test('someone else\'s shared place can be neither edited nor deleted, and cannot be shared onward', () async {
    final (AppServices app, MemoryBackends mem, _, _) = await _ready();
    final String g1 = app.groups.activeGroup!.id;
    mem.places.shares.put(
      '$g1/theirs',
      Place(
        id: 'theirs',
        groupId: g1,
        name: 'Do Bia',
        center: here,
        radiusMeters: 100,
        createdBy: 'bia',
        createdAt: DateTime.now(),
      ),
    );
    await _settle();
    expect(app.groups.sharedWithMe.single.name, 'Do Bia');
    expect(app.groups.myPlaces, isEmpty);
    await expectLater(
      app.groups.savePlace(id: 'theirs', name: 'X', center: here, radiusMeters: 1),
      throwsA(isA<AppException>().having((AppException e) => e.code, 'code', AppErrorCode.permissionDenied)),
    );
    await expectLater(app.groups.deletePlace('theirs'), throwsA(isA<AppException>()));
    await expectLater(app.groups.setPlaceSharing('theirs', <String>{g1}), throwsA(isA<AppException>()));
    app.dispose();
  });

  test('a legacy group place I created is adopted as mine when edited', () async {
    final (AppServices app, MemoryBackends mem, String g1, _) = await _ready();
    mem.places.shares.put(
      '$g1/old',
      Place(id: 'old', groupId: g1, name: 'Antigo', center: here, radiusMeters: 100, createdBy: 'owner', createdAt: DateTime.now()),
    );
    await _settle();
    await app.groups.savePlace(id: 'old', name: 'Antigo 2', center: here, radiusMeters: 100);
    await _settle();
    expect(app.groups.myPlaces.single.sharedGroupIds, <String>[g1]);
    expect((await mem.places.watchPlaces(g1).first).single.name, 'Antigo 2');
    app.dispose();
  });

  test('cannot share with a group I am not in', () async {
    final (AppServices app, _, g1, _) = await _ready();
    final Place p = await app.groups.savePlace(
      name: 'Casa',
      center: here,
      radiusMeters: 100,
      shareWith: <String>{g1, 'not-my-group'},
    );
    expect(p.sharedGroupIds, <String>[g1]);
    app.dispose();
  });
}
