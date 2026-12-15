import 'package:bruci/app/app_services.dart';
import 'package:bruci/app/bruci_app.dart';
import 'package:bruci/bootstrap/memory_backends.dart';
import 'package:bruci/core/l10n/generated/app_localizations.dart';
import 'package:bruci/core/l10n/localized_alert_texts.dart';
import 'package:bruci/data/models/app_settings.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/auth_session.dart';
import 'package:bruci/data/models/circle_member.dart';
import 'package:bruci/core/design/tokens/map_tokens.dart';
import 'package:bruci/features/map/widgets/member_detail_panel.dart';
import 'package:bruci/features/map/widgets/member_row.dart';
import 'package:bruci/shared/widgets/app_bottom_sheet.dart';
import 'package:bruci/shared/widgets/segmented_tabs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('map sheet opens closed with one full row, expands to scroll the '
      'people list, and collapses back', (WidgetTester tester) async {
    final MemoryBackends mem = MemoryBackends(
      session: const AuthSession(uid: 'owner', provider: AuthProvider.google),
      settings: const AppSettings(permissionsPrimerSeen: true),
    );
    final DateTime now = DateTime.now();
    await mem.users.saveUser(
      AppUser(
        uid: 'owner',
        firstName: 'Ana',
        lastName: 'Lima',
        email: 'a@b.c',
        createdAt: now,
        updatedAt: now,
      ),
    );
    final AppServices app = AppServices(
      mem.toBackends(),
      alertTexts: () =>
          LocalizedAlertTexts(lookupAppLocalizations(const Locale('en'))),
    )..start();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await app.circles.createCircle('Family');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      for (int i = 0; i < 14; i++) {
        final AppUser guest = AppUser(
          uid: 'g$i',
          firstName: 'Guest',
          lastName: '$i',
          email: 'g$i@b.c',
          createdAt: now,
          updatedAt: now,
        );
        mem.circles.seedMember(
          CircleMember(
            uid: guest.uid,
            circleId: app.circles.activeCircle!.id,
            firstName: guest.firstName,
            lastName: guest.lastName,
            joinedAt: now,
          ),
        );
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    tester.view.padding = const FakeViewPadding(top: 50, bottom: 30);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 800);
    addTearDown(tester.view.resetPadding);
    await tester.pumpWidget(BruciApp(services: app));
    await tester.pump(const Duration(milliseconds: 500));
    // Let all startup frames and any animations settle so a spurious expand
    // on startup would fail this test.
    await tester.pumpAndSettle();

    double sheetSize() => tester
        .widget<DraggableScrollableSheet>(find.byType(DraggableScrollableSheet))
        .controller!
        .size;
    ScrollController listController() => tester
        .widget<ListView>(find.byKey(const ValueKey<String>('map-sheet')))
        .controller!;
    // A real "hold and throw" has velocity, which is what decides the open
    // or closed target; a plain drag() carries none.
    Future<void> flingHandle(double dy) async {
      await tester.fling(find.byType(SheetHandle), Offset(0, dy), 800);
      await tester.pumpAndSettle();
    }

    final double closed = sheetSize();
    expect(closed, lessThan(0.3));
    expect(
      find.byType(SegmentedTabs),
      findsNothing,
      reason: 'People/Places tabs are hidden in the closed stage',
    );
    expect(
      find.byKey(const ValueKey<String>('closed-members-strip')),
      findsOneWidget,
      reason: 'the closed stage shows the horizontal avatar strip',
    );
    expect(
      find.byKey(const ValueKey<String>('closed-member-owner')),
      findsOneWidget,
    );
    expect(find.byType(MemberRow), findsNothing);
    expect(find.byKey(const ValueKey<String>('add-member')), findsNothing);
    final Rect closedSheetRect = tester.getRect(
      find.byKey(const ValueKey<String>('map-sheet')),
    );
    final Rect closedStrip = tester.getRect(
      find.byKey(const ValueKey<String>('closed-members-strip')),
    );
    expect(
      closedStrip.bottom,
      lessThanOrEqualTo(closedSheetRect.bottom + 1),
      reason: 'the horizontal avatar strip is shown in full, not cropped',
    );

    // Any upward drag on the closed strip opens the sheet.
    await tester.drag(
      find.byKey(const ValueKey<String>('closed-members-strip')),
      const Offset(0, -60),
    );
    await tester.pumpAndSettle();
    expect(
      sheetSize(),
      greaterThan(0.9),
      reason: 'an upward drag opens the sheet, skipping any middle stage',
    );
    expect(find.byType(SegmentedTabs), findsOneWidget);
    expect(find.byType(MemberRow), findsWidgets);
    expect(find.byKey(const ValueKey<String>('add-member')), findsNothing);

    final double tabsTopBeforeScroll =
        tester.getTopLeft(find.byType(SegmentedTabs)).dy;
    final ScrollController list = listController();
    await tester.dragFrom(const Offset(200, 500), const Offset(0, -150));
    await tester.pumpAndSettle();
    expect(
      list.offset,
      greaterThan(0),
      reason: 'the people list scrolls once the sheet is open',
    );
    expect(
      tester.getTopLeft(find.byType(SegmentedTabs)).dy,
      closeTo(tabsTopBeforeScroll, 0.5),
      reason: 'the People/Places tabs stay pinned at the top while scrolling',
    );

    await flingHandle(300);
    expect(
      sheetSize(),
      closeTo(closed, 0.01),
      reason: 'a downward drag closes the sheet back to one row',
    );
    app.dispose();
  });

  testWidgets(
    'tapping a person while closed opens their panel at a fitted size, '
    'and closing it returns to closed',
    (WidgetTester tester) async {
      final MemoryBackends mem = MemoryBackends(
        session: const AuthSession(uid: 'owner', provider: AuthProvider.google),
        settings: const AppSettings(permissionsPrimerSeen: true),
      );
      final DateTime now = DateTime.now();
      await mem.users.saveUser(
        AppUser(
          uid: 'owner',
          firstName: 'Ana',
          lastName: 'Lima',
          email: 'a@b.c',
          createdAt: now,
          updatedAt: now,
        ),
      );
      final AppServices app = AppServices(
        mem.toBackends(),
        alertTexts: () =>
            LocalizedAlertTexts(lookupAppLocalizations(const Locale('en'))),
      )..start();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await app.circles.createCircle('Family');
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      tester.view.padding = const FakeViewPadding(top: 50, bottom: 30);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 800);
      addTearDown(tester.view.resetPadding);
      await tester.pumpWidget(BruciApp(services: app));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      await tester.pump();

      double sheetSize() => tester
          .widget<DraggableScrollableSheet>(
            find.byType(DraggableScrollableSheet),
          )
          .controller!
          .size;
      final double closed = sheetSize();

      await tester.tap(find.byKey(const ValueKey<String>('closed-member-owner')));
      await tester.pump();
      await tester.pumpAndSettle();
      expect(
        find.byType(MemberDetailPanel),
        findsOneWidget,
        reason: 'tapping the closed row opens the person panel',
      );
      expect(
        sheetSize(),
        greaterThan(closed),
        reason: 'the panel opens at a fitted size, not closed',
      );
      expect(
        sheetSize(),
        lessThan(MapTokens.sheetMaxSize - 0.01),
        reason: 'the fitted size is not the fully open stage',
      );

      await tester.tap(
        find.descendant(
          of: find.byType(MemberDetailPanel),
          matching: find.byType(IconButton),
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.byType(MemberDetailPanel), findsNothing);
      expect(
        sheetSize(),
        closeTo(closed, 0.01),
        reason: 'closing the panel returns the sheet to closed',
      );
      app.dispose();
    },
  );
}
