import 'package:bruci/app/app_services.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/l10n/generated/app_localizations.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/core/utils/geo.dart';
import 'package:bruci/data/models/app_settings.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/data/models/circle.dart';
import 'package:bruci/data/models/member_role.dart';
import 'package:bruci/services/location/location_source.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 25));

AppServices _services(MemoryBackends mem) => AppServices(
  mem.toBackends(),
  alertTexts: () => LocalizedAlertTexts(lookupAppLocalizations(const Locale('en'))),
);

void main() {
  test('tracker stays in standard mode until a member is selected, then switches to live mode', () async {
    final MemoryBackends mem = MemoryBackends(
      settings: const AppSettings(permissionsPrimerSeen: true),
    );
    mem.auth.nextSession = const AuthSession(
      uid: 'owner',
      provider: AuthProvider.google,
      displayName: 'Ana Silva',
    );
    final AppServices app = _services(mem)..start();
    addTearDown(app.dispose);
    await _settle();

    await app.session.signInWithGoogle();
    await _settle();
    await app.session.saveProfile(firstName: 'Ana', lastName: 'Silva');
    await _settle();
    final Circle circle = await app.circles.createCircle('Familia', MemberRole.other);
    await _settle();

    // No user selected on the main screen: tracker runs in economical standard mode.
    expect(app.tracker.isTracking, isTrue);
    expect(app.tracker.mode, LocationTrackingMode.standard);
    expect(mem.location.activeMode, LocationTrackingMode.standard);

    // Selecting this member activates high-frequency live mode (5 m / 2 s).
    app.circles.setLiveWatchedMember('owner');
    await _settle();
    expect(app.tracker.mode, LocationTrackingMode.live);
    expect(mem.location.activeMode, LocationTrackingMode.live);
    expect(app.circles.me?.liveWatchUntil, isNotNull);

    // Accurate fix in live mode is published with headingDegrees.
    final DateTime t0 = DateTime.now();
    mem.location.emit(
      LocationFix(
        coordinate: const GeoCoordinate(-23.5505, -46.6333),
        accuracyMeters: 8,
        speedMps: 12.5,
        headingDegrees: 142.0,
        timestamp: t0,
      ),
    );
    await _settle();
    expect(app.circles.me?.location?.headingDegrees, 142.0);
    expect(app.circles.me?.location?.coordinate.latitude, closeTo(-23.5505, 1e-6));

    // Noisy accuracy spike shortly after is discarded in live mode.
    mem.location.emit(
      LocationFix(
        coordinate: const GeoCoordinate(-23.5600, -46.6400),
        accuracyMeters: 120,
        speedMps: 12.5,
        headingDegrees: 142.0,
        timestamp: t0.add(const Duration(seconds: 2)),
      ),
    );
    await _settle();
    expect(app.circles.me?.location?.coordinate.latitude, closeTo(-23.5505, 1e-6));

    // Deselecting returns to economical standard mode and clears the watch lease.
    app.circles.setLiveWatchedMember(null);
    await _settle();
    expect(app.tracker.mode, LocationTrackingMode.standard);
    expect(mem.location.activeMode, LocationTrackingMode.standard);
    expect(app.circles.me?.liveWatchUntil, isNull);

    // Remote viewer writing liveWatchUntil also activates live mode on this device.
    await mem.circles.setLiveWatch(
      circle.id,
      'owner',
      until: DateTime.now().add(const Duration(seconds: 45)),
    );
    await _settle();
    expect(app.tracker.mode, LocationTrackingMode.live);
    expect(mem.location.activeMode, LocationTrackingMode.live);

    await mem.circles.setLiveWatch(circle.id, 'owner', until: null);
    await _settle();
    expect(app.tracker.mode, LocationTrackingMode.standard);
    expect(mem.location.activeMode, LocationTrackingMode.standard);
  });
}
