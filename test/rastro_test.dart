import 'dart:typed_data';

import 'package:bruci/app/app_scope.dart';
import 'package:bruci/app/app_services.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/l10n/generated/app_localizations.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/data/models/app_settings.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/data/models/member_role.dart';
import 'package:bruci/data/models/rastro.dart';
import 'package:bruci/domain/rastro/rastro_rules.dart';
import 'package:bruci/features/feed/feed_screen.dart';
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
    test('strictly validates 3 to 5 seconds duration', () {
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
        durationMs: 4000,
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
        durationMs: 4000,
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
    test('publishes valid 3-5s video and deletes both metadata and storage', () async {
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

        // Publishes valid 4s silent video.
        final Rastro created = await seeded.app.rastros.publishVideo(
          bytes: Uint8List.fromList(<int>[10, 20, 30, 40]),
          duration: const Duration(seconds: 4),
          placeName: 'Parque Ibirapuera',
        );
        expect(seeded.mem.rastros.videos.containsKey(created.storagePath), isTrue);
        expect(seeded.mem.rastros.rastros[created.id], isNotNull);
        expect(
          created.expiresAt.difference(created.createdAt),
          const Duration(hours: 24),
        );

        // Manual deletion removes both Firestore doc and Storage video.
        await seeded.app.rastros.deleteRastro(created);
        expect(seeded.mem.rastros.videos.containsKey(created.storagePath), isFalse);
        expect(seeded.mem.rastros.rastros[created.id], isNull);
      } finally {
        seeded.app.dispose();
      }
    });
  });

  testWidgets(
    'FeedScreen shows Stories avatars and opens vertical Reels viewer on tap',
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
          durationMs: 4000,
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
          durationMs: 3500,
          createdAt: now.subtract(const Duration(minutes: 20)),
          expiresAt: now.add(const Duration(hours: 23)),
        ),
      );

      await tester.pumpWidget(
        _wrap(
          seeded.app,
          FeedScreen(
            rastroVideoBuilder: (_, Rastro r, bool active, bool paused) =>
                ColoredBox(
                  key: ValueKey<String>('fake-video-${r.id}'),
                  color: Colors.black,
                ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // Stories strip with "Seu rastro" and member avatars (no card or header text).
      expect(find.byKey(const ValueKey<String>('rastro-stories-header')), findsOneWidget);
      expect(find.text('Check-ins'), findsNothing);
      expect(find.text('Seu rastro'), findsOneWidget);
      expect(find.text('Mariana'), findsOneWidget);
      expect(find.text('Rodrigo'), findsOneWidget);

      // Tap Mariana's avatar -> opens full-screen vertical Reels viewer.
      await tester.tap(find.byKey(const ValueKey<String>('rastro-avatar-u-mariana')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byKey(const ValueKey<String>('rastro-reels-screen')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('fake-video-r-mariana')), findsOneWidget);
      expect(find.text('Mariana Costa'), findsOneWidget);
      expect(seeded.app.rastros.seenIds.contains('r-mariana'), isTrue);

      // Swipe up vertically (Reels navigation) to Rodrigo's Rastro.
      await tester.drag(
        find.byKey(const ValueKey<String>('rastro-reels-pager')),
        const Offset(0, -500),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byKey(const ValueKey<String>('fake-video-r-rodrigo')), findsOneWidget);
      expect(find.text('Rodrigo Alves'), findsOneWidget);
      expect(seeded.app.rastros.seenIds.contains('r-rodrigo'), isTrue);

      seeded.app.dispose();
    },
  );
}
