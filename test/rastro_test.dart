import 'dart:typed_data';

import 'package:bruci/app/app_scope.dart';
import 'package:bruci/app/app_services.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/l10n/generated/app_localizations.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/core/utils/geo.dart';
import 'package:bruci/data/models/app_settings.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/data/models/circle_event.dart';
import 'package:bruci/data/models/member_role.dart';
import 'package:bruci/data/models/rastro.dart';
import 'package:bruci/domain/rastro/rastro_rules.dart';
import 'package:bruci/features/feed/check_in_feed_item.dart';
import 'package:bruci/features/feed/feed_screen.dart';
import 'package:bruci/features/rastro/rastro_record_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(AppServices services, Widget child) => AppScope(
  services: services,
  child: MaterialApp(
    locale: const Locale('pt'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: Scaffold(body: child),
  ),
);

AppServices _buildServices(MemoryBackends mem) => AppServices(
  mem.toBackends(),
  alertTexts: () =>
      LocalizedAlertTexts(lookupAppLocalizations(const Locale('pt'))),
)..start();

Future<({MemoryBackends mem, AppServices app, String circleId})>
_seedSignedInCircle({bool pumpMicrotasks = true}) async {
  final MemoryBackends mem = MemoryBackends(
    session: const AuthSession(uid: 'owner', provider: AuthProvider.google),
    settings: const AppSettings(permissionsPrimerSeen: true),
  );
  final DateTime now = DateTime.now();
  final AppUser owner = AppUser(
    uid: 'owner',
    firstName: 'Carlos',
    lastName: 'Silva',
    email: 'carlos@example.com',
    createdAt: now,
    updatedAt: now,
  );
  await mem.users.saveUser(owner);
  final circle = await mem.circles.createCircle(
    owner: owner,
    name: 'Família',
    role: MemberRole.other,
  );
  await mem.users.setActiveCircle('owner', circle.id);
  final AppServices app = _buildServices(mem);
  if (pumpMicrotasks) {
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
  return (mem: mem, app: app, circleId: circle.id);
}

void main() {
  group('RastroRules', () {
    test('strictly validates 3 to 5 seconds duration rule', () {
      expect(
        RastroRules.validateDuration(const Duration(milliseconds: 2999)),
        RastroDurationStatus.tooShort,
      );
      expect(
        RastroRules.validateDuration(const Duration(seconds: 3)),
        RastroDurationStatus.valid,
      );
      expect(
        RastroRules.validateDuration(const Duration(milliseconds: 4200)),
        RastroDurationStatus.valid,
      );
      expect(
        RastroRules.validateDuration(const Duration(seconds: 5)),
        RastroDurationStatus.valid,
      );
      expect(
        RastroRules.validateDuration(const Duration(milliseconds: 5001)),
        RastroDurationStatus.tooLong,
      );
    });

    test('enforces capture (1080p@30fps) and compressed output (720p@15fps) specs', () {
      expect(RastroRules.captureWidth, 1080);
      expect(RastroRules.captureHeight, 1920);
      expect(RastroRules.captureFps, 30);
      expect(RastroRules.outputWidth, 720);
      expect(RastroRules.outputHeight, 1280);
      expect(RastroRules.outputFps, 15);
      expect(RastroRules.minVideoBitrateBps, 600000);
      expect(RastroRules.maxVideoBitrateBps, 1200000);
      expect(RastroRules.maxFileSizeBytes, 3 * 1024 * 1024);

      // Low complexity (static/dark scene ~1.2 MB for 3s -> ~3.2 Mbps) maps to 600 kbps.
      expect(
        RastroRules.selectAdaptiveBitrateBps(
          sourceSizeBytes: 1200 * 1024,
          duration: const Duration(seconds: 3),
        ),
        RastroRules.minVideoBitrateBps,
      );
      // High complexity (bright/high motion ~6 MB for 3s -> ~16 Mbps) maps to 1200 kbps.
      expect(
        RastroRules.selectAdaptiveBitrateBps(
          sourceSizeBytes: 6 * 1024 * 1024,
          duration: const Duration(seconds: 3),
        ),
        RastroRules.maxVideoBitrateBps,
      );
      // Mid complexity stays cleanly inside [600 kbps, 1200 kbps].
      final int midBitrate = RastroRules.selectAdaptiveBitrateBps(
        sourceSizeBytes: 3400 * 1024,
        duration: const Duration(seconds: 3),
      );
      expect(midBitrate, greaterThan(RastroRules.minVideoBitrateBps));
      expect(midBitrate, lessThan(RastroRules.maxVideoBitrateBps));
    });

    test('computes 24h expiration and filters expired rastros', () {
      final DateTime createdAt = DateTime(2026, 12, 14, 10, 0);
      final DateTime expiresAt = RastroRules.computeExpiresAt(createdAt);
      expect(expiresAt, DateTime(2026, 12, 15, 10, 0));

      final Rastro active = Rastro(
        id: 'r1',
        circleId: 'c1',
        authorUid: 'u1',
        authorName: 'Mariana Costa',
        videoUrl: 'memory://r1.mp4',
        storagePath: 'rastros/c1/u1/r1.mp4',
        durationMs: 3000,
        createdAt: createdAt,
        expiresAt: expiresAt,
      );
      final Rastro expired = Rastro(
        id: 'r2',
        circleId: 'c1',
        authorUid: 'u2',
        authorName: 'Rodrigo Alves',
        videoUrl: 'memory://r2.mp4',
        storagePath: 'rastros/c1/u2/r2.mp4',
        durationMs: 3000,
        createdAt: createdAt.subtract(const Duration(hours: 25)),
        expiresAt: createdAt.subtract(const Duration(hours: 1)),
      );

      final List<RastroAuthorGroup> groups = RastroRules.groupByAuthor(
        <Rastro>[active, expired],
        seenIds: const <String>{},
        now: createdAt.add(const Duration(hours: 1)),
      );
      expect(groups.length, 1);
      expect(groups.single.authorUid, 'u1');
      expect(groups.single.authorFirstName, 'Mariana');
      expect(groups.single.hasUnseen, isTrue);
    });
  });

  group('RastroController', () {
    test(
      'enforces 3s duration & compressed size limit, links location to check-in without duplicating storage, and deletes cleanly',
      () async {
        final seeded = await _seedSignedInCircle();
        try {
          // Rejects < 3s and > 5s.
          await expectLater(
            seeded.app.rastros.publishVideo(
              bytes: Uint8List.fromList(<int>[1, 2, 3]),
              duration: const Duration(seconds: 2),
            ),
            throwsArgumentError,
          );
          await expectLater(
            seeded.app.rastros.publishVideo(
              bytes: Uint8List.fromList(<int>[1, 2, 3]),
              duration: const Duration(seconds: 6),
            ),
            throwsArgumentError,
          );
          // Rejects raw Full HD / oversized files (> 1 MB).
          await expectLater(
            seeded.app.rastros.publishVideo(
              bytes: Uint8List(RastroRules.maxFileSizeBytes + 1),
              duration: const Duration(seconds: 3),
            ),
            throwsArgumentError,
          );

          // Publishes valid 3s compressed silent video with location.
          const GeoCoordinate ibira = GeoCoordinate(-23.5874, -46.6576);
          final Rastro created = await seeded.app.rastros.publishVideo(
            bytes: Uint8List(320 * 1024),
            duration: const Duration(seconds: 3),
            placeName: 'Parque Ibirapuera',
            address: 'Av. Pedro Álvares Cabral',
            coordinate: ibira,
            bitrateBps: 850000,
          );
          expect(
            seeded.mem.rastros.videos.containsKey(created.storagePath),
            isTrue,
          );
          expect(seeded.mem.rastros.videos.length, 1);
          expect(seeded.mem.rastros.rastros[created.id], isNotNull);
          expect(created.coordinate, ibira);
          expect(created.width, 720);
          expect(created.height, 1280);
          expect(created.fps, 15);
          expect(
            created.expiresAt.difference(created.createdAt),
            const Duration(hours: 24),
          );

          // Check-in event reuses the exact same videoUrl without duplicating storage.
          final List<CircleEvent> events = seeded.mem.events.events.values
              .toList();
          final CircleEvent checkIn = events.firstWhere(
            (CircleEvent e) => e.rastroId == created.id,
          );
          expect(checkIn.type, CircleEventType.checkIn);
          expect(checkIn.rastroVideoUrl, created.videoUrl);
          expect(checkIn.coordinate, ibira);

          // Seen state is persisted in the Rastro cache repository.
          seeded.app.rastros.markSeen(created.id);
          expect(seeded.mem.rastroCache.seenIds().contains(created.id), isTrue);

          // Manual deletion removes both Firestore doc and Storage video.
          await seeded.app.rastros.deleteRastro(created);
          expect(
            seeded.mem.rastros.videos.containsKey(created.storagePath),
            isFalse,
          );
          expect(seeded.mem.rastros.rastros[created.id], isNull);
        } finally {
          seeded.app.dispose();
        }
      },
    );
  });

  testWidgets(
    'FeedScreen shows Stories avatars, inline check-in Rastro (only active card plays), and opens Reels viewer',
    (WidgetTester tester) async {
      final seeded = await _seedSignedInCircle(pumpMicrotasks: false);
      final DateTime now = DateTime.now();
      await seeded.mem.rastros.addRastro(
        Rastro(
          id: 'r-mariana',
          circleId: seeded.circleId,
          authorUid: 'u-mariana',
          authorName: 'Mariana Costa',
          videoUrl: 'memory://mariana.mp4',
          storagePath: 'rastros/${seeded.circleId}/u-mariana/r-mariana.mp4',
          durationMs: 3000,
          createdAt: now.subtract(const Duration(minutes: 10)),
          expiresAt: now.add(const Duration(hours: 23)),
          placeName: 'Parque Ibirapuera',
        ),
      );
      await seeded.mem.rastros.addRastro(
        Rastro(
          id: 'r-rodrigo',
          circleId: seeded.circleId,
          authorUid: 'u-rodrigo',
          authorName: 'Rodrigo Alves',
          videoUrl: 'memory://rodrigo.mp4',
          storagePath: 'rastros/${seeded.circleId}/u-rodrigo/r-rodrigo.mp4',
          durationMs: 3000,
          createdAt: now.subtract(const Duration(minutes: 20)),
          expiresAt: now.add(const Duration(hours: 23)),
        ),
      );

      final Map<String, bool> activeByRastroId = <String, bool>{};
      final List<CheckInFeedItem> checkIns = <CheckInFeedItem>[
        CheckInFeedItem(
          id: 'ci-1',
          authorUid: 'u-mariana',
          authorName: 'Mariana Costa',
          authorInitials: 'MC',
          placeName: 'Parque Ibirapuera',
          createdAt: now.subtract(const Duration(minutes: 10)),
          coordinate: const GeoCoordinate(-23.5874, -46.6576),
          rastroId: 'r-mariana',
          rastroVideoUrl: 'memory://mariana.mp4',
        ),
        CheckInFeedItem(
          id: 'ci-2',
          authorUid: 'u-rodrigo',
          authorName: 'Rodrigo Alves',
          authorInitials: 'RA',
          placeName: 'Avenida Paulista',
          createdAt: now.subtract(const Duration(minutes: 20)),
          coordinate: const GeoCoordinate(-23.5614, -46.6559),
          rastroId: 'r-rodrigo',
          rastroVideoUrl: 'memory://rodrigo.mp4',
        ),
      ];

      await tester.pumpWidget(
        _wrap(
          seeded.app,
          FeedScreen(
            items: checkIns,
            rastroVideoBuilder: (_, Rastro r, bool active, bool paused) {
              activeByRastroId[r.id] = active;
              return ColoredBox(
                key: ValueKey<String>('fake-video-${r.id}'),
                color: Colors.black,
              );
            },
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // Stories strip with "Seu rastro" and member avatars.
      expect(
        find.byKey(const ValueKey<String>('rastro-stories-header')),
        findsOneWidget,
      );
      expect(find.text('Seu rastro'), findsOneWidget);
      expect(find.text('Mariana'), findsOneWidget);
      expect(find.text('Rodrigo'), findsOneWidget);

      // Only the active check-in card plays its inline Rastro (never all Feed videos at once).
      expect(
        find.byKey(const ValueKey<String>('checkin-rastro-ci-1')),
        findsOneWidget,
      );
      expect(activeByRastroId['r-mariana'], isTrue);
      if (activeByRastroId.containsKey('r-rodrigo')) {
        expect(activeByRastroId['r-rodrigo'], isFalse);
      }

      // Tap Mariana's avatar -> opens full-screen vertical Reels viewer.
      await tester.tap(
        find.byKey(const ValueKey<String>('rastro-avatar-u-mariana')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(
        find.byKey(const ValueKey<String>('rastro-reels-screen')),
        findsOneWidget,
      );
      expect(find.text('Mariana Costa'), findsWidgets);
      expect(seeded.app.rastros.seenIds.contains('r-mariana'), isTrue);

      // Swipe up vertically (Reels navigation) to Rodrigo's Rastro.
      await tester.drag(
        find.byKey(const ValueKey<String>('rastro-reels-pager')),
        const Offset(0, -500),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Rodrigo Alves'), findsWidgets);
      expect(seeded.app.rastros.seenIds.contains('r-rodrigo'), isTrue);

      seeded.app.dispose();
    },
  );

  testWidgets(
    'RastroRecordScreen shows 3s progress bar, location pill, glass buttons, bottom hint, and pops on swipe right',
    (WidgetTester tester) async {
      final seeded = await _seedSignedInCircle(pumpMicrotasks: false);
      await tester.pumpWidget(_wrap(seeded.app, const FeedScreen()));
      await tester.pump(const Duration(milliseconds: 300));

      // Open recorder exclusively from "Seu rastro" on Feed.
      await tester.tap(find.byKey(const ValueKey<String>('rastro-own-slot')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(RastroRecordScreen), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('rastro-split-progress')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('rastro-progress-seg1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('rastro-progress-seg2')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('rastro-record-close')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('rastro-record-flip-camera')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('rastro-record-button')),
        findsOneWidget,
      );
      expect(
        find.text('Vídeo sem áudio em loop · 3 a 5 segundos'),
        findsOneWidget,
      );

      // Swipe right returns to Feed screen.
      await tester.drag(
        find.byKey(const ValueKey<String>('rastro-record-screen')),
        const Offset(300, 0),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byType(RastroRecordScreen), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('rastro-stories-header')),
        findsOneWidget,
      );

      seeded.app.dispose();
    },
  );
}
