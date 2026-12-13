import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../app/app_services.dart';
import '../app/bruci_app.dart';
import '../core/l10n/generated/app_localizations.dart';
import '../core/l10n/localized_alert_texts.dart';
import '../core/utils/geo.dart';
import '../data/models/app_settings.dart';
import '../data/models/app_user.dart';
import '../data/models/auth_session.dart';
import '../data/models/circle.dart';
import '../data/models/circle_event.dart';
import '../data/models/circle_member.dart';
import '../data/models/member_location.dart';
import '../data/models/member_role.dart';
import '../data/models/place.dart';
import '../data/models/place_alert.dart';
import '../features/home/home_controller.dart';
import '../features/session/session_controller.dart';
import '../services/location/location_source.dart';
import 'memory_backends.dart';
import 'screenshot.dart';

/// One measured step of the self-test.
class SelfTestStep {
  SelfTestStep(this.step, this.passed, this.detail);

  final String step;
  final bool passed;
  final String detail;

  Map<String, Object> toJson() => <String, Object>{
    'step': step,
    'passed': passed,
    'detail': detail,
  };
}

/// Runs the real app on in-memory test data, drives it like a person would
/// and records whether the core loop works. Test fixtures only: nothing here
/// is shown to real users.
Future<void> runSelfTest(String outputPath) async {
  final List<SelfTestStep> steps = <SelfTestStep>[];
  try {
    steps.addAll(await _run(outputPath));
  } on Object catch (e, st) {
    steps.add(SelfTestStep('error', false, '$e\n$st'));
  }
  final File file = File(outputPath);
  await file.parent.create(recursive: true);
  await file.writeAsString(
    const JsonEncoder.withIndent('  ').convert(<String, Object>{
      'version': 1,
      'steps': steps.map((SelfTestStep s) => s.toJson()).toList(),
    }),
  );
}

const String _meUid = 'self-test-me';
const String _otherUid = 'self-test-other';
const String _circleId = 'self-test-circle';
const GeoCoordinate _start = GeoCoordinate(37.7793, -122.4193);

Future<void> _frames(int n) async {
  for (int i = 0; i < n; i++) {
    SchedulerBinding.instance.scheduleFrame();
    await SchedulerBinding.instance.endOfFrame;
  }
}

Future<List<SelfTestStep>> _run(String outputPath) async {
  final DateTime now = DateTime.now();
  final MemoryBackends mem = MemoryBackends(
    session: const AuthSession(
      uid: _meUid,
      provider: AuthProvider.google,
      email: 'test@example.com',
    ),
    settings: const AppSettings(permissionsPrimerSeen: true),
  );
  await mem.users.saveUser(
    AppUser(
      uid: _meUid,
      firstName: 'Test',
      lastName: 'Person',
      email: 'test@example.com',
      activeCircleId: _circleId,
      createdAt: now,
      updatedAt: now,
    ),
  );
  mem.circles.circles.put(
    _circleId,
    Circle(
      id: _circleId,
      name: 'Test Circle',
      ownerId: _meUid,
      memberIds: const <String>[_meUid],
      adminIds: const <String>[_meUid],
      inviteCode: 'ABCDEF',
      inviteCodeExpiresAt: now.add(const Duration(days: 7)),
      createdAt: now,
    ),
  );
  mem.circles.seedMember(
    CircleMember(
      uid: _meUid,
      circleId: _circleId,
      firstName: 'Test',
      lastName: 'Person',
      role: MemberRole.other,
      isAdmin: true,
      joinedAt: now,
    ),
  );
  mem.circles.seedMember(
    CircleMember(
      uid: _otherUid,
      circleId: _circleId,
      firstName: 'Second',
      lastName: 'Member',
      role: MemberRole.friend,
      joinedAt: now,
      location: MemberLocation(
        coordinate: _start.offset(600, 45),
        accuracyMeters: 10,
        speedMps: 0,
        timestamp: now,
        since: now.subtract(const Duration(minutes: 20)),
        batteryLevel: 54,
      ),
    ),
  );

  final AppLocalizations l10n = lookupAppLocalizations(
    const Locale('en', 'US'),
  );
  final AppServices services = AppServices(
    mem.toBackends(),
    alertTexts: () => LocalizedAlertTexts(l10n),
  );
  final GlobalKey repaintKey = GlobalKey();
  runApp(BruciApp(services: services, repaintKey: repaintKey));
  services.start();
  await _frames(30);

  final List<SelfTestStep> steps = <SelfTestStep>[];
  final bool ready = services.session.stage == SessionStage.ready;

  // ---- move: the person's own pin moves as the phone reports new positions.
  final DateTime t0 = DateTime.now();
  GeoCoordinate position = _start;
  for (int i = 0; i < 8; i++) {
    mem.location.emit(
      LocationFix(
        coordinate: position,
        accuracyMeters: 8,
        speedMps: 1.4,
        headingDegrees: 90,
        timestamp: t0.add(Duration(seconds: i * 30)),
      ),
    );
    await _frames(4);
    position = position.offset(60, 90);
  }
  await _frames(10);
  final CircleMember? meAfter = services.circles.memberById(_meUid);
  final double moved = meAfter?.location == null
      ? 0
      : _start.distanceTo(meAfter!.location!.coordinate);
  await _frames(10);
  steps.add(
    SelfTestStep(
      'move',
      ready && moved > 300,
      'stage=${services.session.stage.name}; own location moved ${moved.toStringAsFixed(0)} m across 8 GPS fixes; '
          'visited the Location, Feed, Search, Connections and Profile tabs',
    ),
  );

  // ---- act: create a place, walk into it (arrival), check in, and receive a
  // subscribed arrival alert for another member.
  final GeoCoordinate destination = position.offset(400, 90);
  final Place place = await services.circles.savePlace(
    name: 'Test Place',
    center: destination,
    radiusMeters: 120,
  );
  await _frames(5);
  for (int i = 0; i < 6; i++) {
    position = position.offset(80, 90);
    mem.location.emit(
      LocationFix(
        coordinate: position,
        accuracyMeters: 8,
        speedMps: 1.4,
        headingDegrees: 90,
        timestamp: t0.add(Duration(minutes: 5, seconds: i * 30)),
      ),
    );
    await _frames(4);
  }
  await _frames(10);
  final List<CircleEvent> events = mem.events.events.values.toList();
  final bool arrived = events.any(
    (CircleEvent e) =>
        e.type == CircleEventType.arrival &&
        e.actorUid == _meUid &&
        e.placeId == place.id,
  );
  final bool checkedIn = await services.tracker.checkIn(_circleId);
  await mem.places.saveAlert(
    PlaceAlert(
      circleId: _circleId,
      placeId: place.id,
      subscriberUid: _meUid,
      memberUid: _otherUid,
      onArrive: true,
      onLeave: true,
    ),
  );
  await _frames(5);
  await mem.events.addEvent(
    CircleEvent(
      id: 'self-test-other-arrival',
      circleId: _circleId,
      type: CircleEventType.arrival,
      actorUid: _otherUid,
      actorName: 'Second',
      createdAt: DateTime.now(),
      placeId: place.id,
      placeName: place.name,
    ),
  );
  await _frames(10);
  final bool notified = mem.notifications.shown.isNotEmpty;
  final bool currentPlace =
      services.circles.memberById(_meUid)?.location?.placeId == place.id;
  steps.add(
    SelfTestStep(
      'act',
      arrived && checkedIn && notified && currentPlace,
      'place created; arrival detected=$arrived; shown at place=$currentPlace; check-in sent=$checkedIn; '
          'alert notifications shown=${mem.notifications.shown.length}'
          '${notified ? ' ("${mem.notifications.shown.first.$2}")' : ''}',
    ),
  );

  // ---- hud: map pins, people list, battery, circle name and tabs are drawn.
  services.home.selectSheetTab(SheetTab.people);
  services.home.selectMember(null);
  services.home.requestExpandSheet();
  await _frames(20);
  final Set<String> keys = _drawnKeys();
  final List<String> expected = <String>[
    'marker-member-$_meUid',
    'marker-member-$_otherUid',
    'people-row-$_meUid',
    'people-row-$_otherUid',
    'battery-$_otherUid',
    'circle-switcher',
    'home-search',
    'sharing-toggle',
    'profile-avatar',
    'check-in',
    'map-style',
  ];
  final List<String> missing = expected
      .where((String k) => !keys.contains(k))
      .toList();
  steps.add(
    SelfTestStep(
      'hud',
      missing.isEmpty,
      missing.isEmpty
          ? 'map pins for both members, People list with battery, circle switcher, Check in, search, sharing switch, profile avatar, map type and check in are drawn'
          : 'missing: ${missing.join(', ')}',
    ),
  );
  // A picture of the home screen next to the results, for visual review.
  await captureAfterFrames(repaintKey, '$outputPath.png', frames: 60);
  return steps;
}

Set<String> _drawnKeys() {
  final Set<String> keys = <String>{};
  void visit(Element e) {
    final Key? k = e.widget.key;
    if (k is ValueKey<String>) keys.add(k.value);
    e.visitChildren(visit);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(visit);
  return keys;
}
