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
import 'package:bruci/data/models/event_comment.dart';
import 'package:bruci/data/models/member_role.dart';
import 'package:bruci/features/feed/check_in_feed_item.dart';
import 'package:bruci/features/feed/feed_screen.dart';
import 'package:bruci/services/platform/external_actions.dart';
import 'package:bruci/shared/widgets/app_map.dart';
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

MemoryBackends _memoryBackends() => MemoryBackends(
  session: const AuthSession(uid: 'owner', provider: AuthProvider.google),
  settings: const AppSettings(permissionsPrimerSeen: true),
);

void main() {
  testWidgets(
    'FeedScreen shows map and empty card when there are no check-ins yet',
    (WidgetTester tester) async {
      final AppServices app = _buildServices(_memoryBackends());
      await tester.pumpWidget(_wrap(app, const FeedScreen()));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(AppMap), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('feed-empty-card')), findsOneWidget);
      expect(
        find.text('Aqui aparecerão os check-ins dos seus seguidos'),
        findsOneWidget,
      );

      app.dispose();
    },
  );

  testWidgets(
    'FeedScreen renders check-in cards, opens route directions, and updates map only on scroll end',
    (WidgetTester tester) async {
      final MemoryBackends mem = _memoryBackends();
      final RecordingExternalActions external = mem.actions;
      final AppServices app = _buildServices(mem);
      final DateTime now = DateTime.now();
      final List<CheckInFeedItem> items = <CheckInFeedItem>[
        CheckInFeedItem(
          id: 'c1',
          authorUid: 'u1',
          authorName: 'Mariana Costa',
          authorInitials: 'MC',
          placeName: 'Parque Ibirapuera',
          createdAt: now.subtract(const Duration(minutes: 12)),
          coordinate: const GeoCoordinate(-23.5874, -46.6576),
          groupName: 'Família',
          message: 'Caminhada com o Bruce!',
        ),
        CheckInFeedItem(
          id: 'c2',
          authorUid: 'u2',
          authorName: 'Rodrigo Alves',
          authorInitials: 'RA',
          placeName: 'Escritório Centro',
          createdAt: now.subtract(const Duration(minutes: 45)),
          coordinate: const GeoCoordinate(-23.5505, -46.6333),
          groupName: 'Amigos',
          message: 'Cheguei no escritório',
        ),
        CheckInFeedItem(
          id: 'c3',
          authorUid: 'u3',
          authorName: 'Lucas & Bruce',
          authorInitials: 'LB',
          placeName: 'Clínica PetCare',
          createdAt: now.subtract(const Duration(hours: 1)),
          coordinate: const GeoCoordinate(-23.5629, -46.6544),
        ),
        CheckInFeedItem(
          id: 'c4',
          authorUid: 'u4',
          authorName: 'Ana Paula',
          authorInitials: 'AP',
          placeName: 'Avenida Paulista',
          createdAt: now.subtract(const Duration(hours: 2)),
          coordinate: const GeoCoordinate(-23.5614, -46.6559),
          groupName: 'Família',
          message: 'Café da tarde por aqui',
        ),
        CheckInFeedItem(
          id: 'c5',
          authorUid: 'u5',
          authorName: 'Bruno Lima',
          authorInitials: 'BL',
          placeName: 'Pinheiros',
          createdAt: now.subtract(const Duration(hours: 3)),
          coordinate: const GeoCoordinate(-23.5667, -46.6908),
        ),
      ];

      final List<String> activeChanges = <String>[];

      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 820);
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        _wrap(
          app,
          FeedScreen(
            items: items,
            onActiveCheckInChanged: (CheckInFeedItem item) =>
                activeChanges.add(item.id),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(AppMap), findsOneWidget);
      expect(find.text('Mariana Costa'), findsOneWidget);
      expect(find.text('Família'), findsOneWidget);
      expect(find.text('Parque Ibirapuera'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('checkin-react-c1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('checkin-comment-c1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('checkin-location-card-c1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('checkin-route-c1')),
        findsNothing,
      );
      expect(find.text('Reagir'), findsNothing);
      expect(find.text('Traçar rota'), findsNothing);
      expect(find.text('Pingar'), findsNothing);
      expect(find.text('Chegou bem'), findsNothing);

      // Tapping the location card opens directions to the check-in's coordinate.
      await tester.tap(
        find.byKey(const ValueKey<String>('checkin-location-card-c1')),
      );
      await tester.pump();
      expect(
        external.log,
        contains('directions:${items.first.coordinate}'),
      );

      // Start dragging without lifting the pointer: active check-in must NOT
      // change while the user is still scrolling.
      final TestGesture gesture = await tester.startGesture(
        const Offset(200, 560),
      );
      await gesture.moveBy(const Offset(0, -240));
      await tester.pump();
      expect(activeChanges, isEmpty);

      // Release pointer and let scroll + snap settle: now the topmost card
      // aligns to the top of the feed area at full opacity, and the next card
      // below it is also fully visible.
      await gesture.up();
      await tester.pumpAndSettle();
      expect(activeChanges, isNotEmpty);
      expect(activeChanges.last, isNot('c1'));

      final Finder activeCard = find.byKey(
        ValueKey<String>('checkin-card-${activeChanges.last}'),
      );
      final double snappedCardTop = tester.getTopLeft(activeCard).dy;
      final double feedTop = 820 * 0.36 + 6;
      expect((snappedCardTop - feedTop).abs(), lessThanOrEqualTo(2));

      // Active card is not wrapped in ShaderMask, so it renders at full clarity.
      expect(
        find.ancestor(of: activeCard, matching: find.byType(ShaderMask)),
        findsNothing,
      );

      app.dispose();
    },
  );

  testWidgets('FeedScreen streams check-in events from the active circle repository', (
    WidgetTester tester,
  ) async {
    final MemoryBackends mem = _memoryBackends();
    final DateTime now = DateTime.now();
    await mem.users.saveUser(
      AppUser(
        uid: 'owner',
        firstName: 'Ana',
        lastName: 'Silva',
        email: 'ana@example.com',
        createdAt: now,
        updatedAt: now,
      ),
    );
    final AppServices app = _buildServices(mem);
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final circle = await app.circles.createCircle('Família', MemberRole.mom);
      await mem.events.addEvent(
        CircleEvent(
          id: 'ev-1',
          circleId: circle.id,
          type: CircleEventType.checkIn,
          actorUid: 'fake-mariana',
          actorName: 'Mariana Costa',
          groupName: 'Família',
          placeName: 'Parque Ibirapuera',
          message: 'Caminhada com o Bruce!',
          coordinate: const GeoCoordinate(-23.5874, -46.6576),
          createdAt: now.subtract(const Duration(minutes: 10)),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });

    await tester.pumpWidget(_wrap(app, const FeedScreen()));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Mariana Costa'), findsOneWidget);
    expect(find.text('Família'), findsOneWidget);
    expect(find.text('Caminhada com o Bruce!'), findsOneWidget);

    app.dispose();
  });

  testWidgets(
    'CheckInFeedCard opens 6-emoji reaction picker and updates Facebook-style summary',
    (WidgetTester tester) async {
      final MemoryBackends mem = _memoryBackends();
      final AppServices app = _buildServices(mem);
      final DateTime now = DateTime.now();
      final List<CheckInFeedItem> items = <CheckInFeedItem>[
        CheckInFeedItem(
          id: 'c1',
          authorUid: 'u1',
          authorName: 'Mariana Costa',
          authorInitials: 'MC',
          placeName: 'Parque Ibirapuera',
          createdAt: now.subtract(const Duration(minutes: 12)),
          coordinate: const GeoCoordinate(-23.5874, -46.6576),
          groupNames: const <String>['Família', 'Pet'],
          reactions: const <String, CheckInReaction>{
            'u2': CheckInReaction.love,
            'u3': CheckInReaction.celebrate,
          },
          commentCount: 3,
        ),
      ];

      await tester.pumpWidget(_wrap(app, FeedScreen(items: items)));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('2 pessoas reagiram'), findsOneWidget);
      expect(find.text('3 comentários'), findsOneWidget);
      final double reactionsX = tester
          .getTopLeft(
            find.byKey(const ValueKey<String>('checkin-reactions-summary-c1')),
          )
          .dx;
      final double commentsX = tester
          .getTopLeft(
            find.byKey(const ValueKey<String>('checkin-comments-count-c1')),
          )
          .dx;
      final double metaY = tester
          .getTopLeft(find.byKey(const ValueKey<String>('checkin-meta-row-c1')))
          .dy;
      final double commentBtnY = tester
          .getTopLeft(find.byKey(const ValueKey<String>('checkin-comment-c1')))
          .dy;
      expect(reactionsX, lessThan(commentsX));
      expect(metaY, lessThan(commentBtnY));

      // Tap React button -> floating menu with 6 real emojis appears.
      await tester.tap(find.byKey(const ValueKey<String>('checkin-react-c1')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey<String>('reaction-picker-c1')),
        findsOneWidget,
      );
      for (final CheckInReaction r in CheckInReaction.values) {
        expect(
          find.byKey(ValueKey<String>('reaction-option-c1-${r.name}')),
          findsOneWidget,
        );
      }

      // Pick "support" (🙌) -> picker closes and summary shows "Você e mais 2 pessoas".
      await tester.tap(
        find.byKey(const ValueKey<String>('reaction-option-c1-support')),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey<String>('reaction-picker-c1')),
        findsNothing,
      );
      expect(find.text('Você e mais 2 pessoas'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('checkin-react-c1')),
          matching: find.text('🙌'),
        ),
        findsOneWidget,
      );

      app.dispose();
    },
  );

  testWidgets(
    'Comment button opens full-screen sheet, supports 1-level replies, and triggers reply notification event',
    (WidgetTester tester) async {
      final MemoryBackends mem = _memoryBackends();
      final DateTime now = DateTime.now();
      await mem.users.saveUser(
        AppUser(
          uid: 'owner',
          firstName: 'Ana',
          lastName: 'Silva',
          email: 'ana@example.com',
          createdAt: now,
          updatedAt: now,
        ),
      );
      final AppServices app = _buildServices(mem);
      late String circleId;
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        final circle = await app.circles.createCircle('Família', MemberRole.mom);
        circleId = circle.id;
        await mem.events.addEvent(
          CircleEvent(
            id: 'ev-1',
            circleId: circleId,
            type: CircleEventType.checkIn,
            actorUid: 'fake-mariana',
            actorName: 'Mariana Costa',
            placeName: 'Parque Ibirapuera',
            coordinate: const GeoCoordinate(-23.5874, -46.6576),
            createdAt: now.subtract(const Duration(minutes: 15)),
          ),
        );
        await mem.events.addComment(
          EventComment(
            id: 'cm-old',
            circleId: circleId,
            eventId: 'ev-1',
            authorUid: 'fake-rodrigo',
            authorName: 'Rodrigo Alves',
            text: 'Comentário mais antigo',
            createdAt: now.subtract(const Duration(minutes: 10)),
          ),
        );
        await mem.events.addComment(
          EventComment(
            id: 'cm-new',
            circleId: circleId,
            eventId: 'ev-1',
            authorUid: 'fake-fernanda',
            authorName: 'Fernanda Dias',
            text: 'Comentário mais recente',
            createdAt: now.subtract(const Duration(minutes: 2)),
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });

      await tester.pumpWidget(_wrap(app, const FeedScreen()));
      await tester.pump(const Duration(milliseconds: 300));

      // Tap Comment button -> full-screen modal sheet opens.
      await tester.tap(find.byKey(const ValueKey<String>('checkin-comment-ev-1')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('checkin-comments-sheet')),
        findsOneWidget,
      );
      // Newest comment appears above older comment.
      final double newestY = tester
          .getTopLeft(find.byKey(const ValueKey<String>('comment-item-cm-new')))
          .dy;
      final double oldestY = tester
          .getTopLeft(find.byKey(const ValueKey<String>('comment-item-cm-old')))
          .dy;
      expect(newestY, lessThan(oldestY));

      // Reply to Fernanda's comment -> shows replying banner, sends 1-level reply,
      // and creates a commentReply event targeting Fernanda.
      await tester.tap(find.byKey(const ValueKey<String>('comment-reply-cm-new')));
      await tester.pump();
      expect(find.text('Respondendo a Fernanda Dias'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey<String>('comment-input')),
        'Com certeza!',
      );
      await tester.tap(find.byKey(const ValueKey<String>('comment-send')));
      await tester.pumpAndSettle();

      expect(find.text('Com certeza!'), findsOneWidget);
      // Replies have no nested Reply button (single-level nesting only).
      final EventComment reply = mem.events.comments.values.firstWhere(
        (EventComment c) => c.text == 'Com certeza!',
      );
      expect(reply.parentCommentId, 'cm-new');
      expect(
        find.byKey(ValueKey<String>('comment-reply-${reply.id}')),
        findsNothing,
      );

      // Notification event created for Fernanda.
      final bool hasReplyEvent = mem.events.events.values.any(
        (CircleEvent e) =>
            e.type == CircleEventType.commentReply &&
            e.targetUid == 'fake-fernanda' &&
            e.actorUid == 'owner',
      );
      expect(hasReplyEvent, isTrue);

      app.dispose();
    },
  );
}
