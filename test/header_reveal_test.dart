import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/features/finance/domain/dates.dart';
import 'package:soma/features/finance/domain/ledger.dart';
import 'package:soma/main.dart';

void main() {
  late Store store;
  setUp(() async {
    store = Store(await Hive.openBox<String>('reveal', bytes: Uint8List(0)));
    for (var i = 0; i < 40; i++) {
      await store.write(
        (b) => b.create(Bill('Conta $i', 1000, day(DateTime.now()))),
      );
    }
  });
  tearDown(() async => Hive.close());

  testWidgets('Calendário alterna as abas por toque e gesto', (t) async {
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.tabs[1]));
    await t.pumpAndSettle();
    int selected() => t.widget<FilterTabs>(find.byType(FilterTabs).first).index;
    expect(selected(), 1);
    await t.tap(find.text(S.views.first.toUpperCase()));
    await t.pump();
    await t.pump(const Duration(milliseconds: 40));
    await t.tap(find.byType(SwipePages));
    await t.pumpAndSettle();
    expect(
      t.widget<PageView>(find.byType(PageView)).controller!.page,
      selected(),
    );
    await t.tap(find.text(S.views.first.toUpperCase()));
    await t.pumpAndSettle();
    expect(selected(), 3);
    await t.tap(find.byTooltip(S.next));
    await t.pumpAndSettle();
    expect(find.text(shortDate(addDays(DateTime.now(), 1))), findsWidgets);
    await t.tap(find.byTooltip(S.previous));
    await t.pumpAndSettle();
    await t.fling(find.byType(SwipePages), const Offset(500, 0), 1200);
    await t.pumpAndSettle();
    expect(selected(), 2);
    await t.tap(find.text(S.views.last.toUpperCase()));
    await t.pump();
    await t.pump(const Duration(milliseconds: 40));
    await t.tap(find.text(S.views.first.toUpperCase()));
    await t.pumpAndSettle();
    expect(selected(), 3);
    expect(find.text(shortDate(DateTime.now())), findsWidgets);
    expect(find.byType(CalendarCell), findsNothing);
    expect(t.widget<PageView>(find.byType(PageView)).controller!.page, 3);
    await t.tap(find.text(S.views[1].toUpperCase()));
    await t.pump();
    await t.pump(const Duration(milliseconds: 16));
    await t.pump(const Duration(milliseconds: 16));
    await t.tap(find.text(S.views.first.toUpperCase()));
    await t.pumpAndSettle();
    expect(selected(), 3);
    expect(find.byType(CalendarCell), findsNothing);
    expect(t.widget<PageView>(find.byType(PageView)).controller!.page, 3);
  });

  testWidgets('Rolagem vertical não reconstrói o conteúdo da aba', (t) async {
    var builds = 0;
    await t.pumpWidget(
      MaterialApp(
        home: SwipePages(
          index: 0,
          count: 4,
          onChanged: (_) {},
          builder: (_, _) {
            builds++;
            return const SizedBox(key: ValueKey('content'), height: 4000);
          },
        ),
      ),
    );
    await t.pumpAndSettle();
    final initial = builds;
    final view = find.byType(CustomScrollView);
    await t.fling(view, const Offset(0, -600), 1500);
    await t.pumpAndSettle();
    expect(t.getTopLeft(find.byKey(const ValueKey('content'))).dy, lessThan(0));
    expect(builds, initial);
  });

  for (final distance in [24.0, 40.0]) {
    testWidgets('Cabeçalho volta com $distance px para cima', (t) async {
      await t.pumpWidget(Soma(store));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip(S.accounts));
      await t.pumpAndSettle();
      final list = find.byType(CustomScrollView).first;
      final shown = t.getRect(find.byType(FilterTabs)).bottom;
      double visible() =>
          t.getRect(find.byType(FilterTabs)).bottom.clamp(0, 999);

      await t.fling(list, const Offset(0, -2000), 3000);
      await t.pumpAndSettle();

      final gesture = await t.startGesture(t.getCenter(list));
      for (var k = 0; k < (distance / 4).round(); k++) {
        await gesture.moveBy(const Offset(0, 4));
        await t.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
      await t.pumpAndSettle();
      expect(visible(), shown);
    });
  }

  testWidgets('Cabeçalho acompanha o dedo e anima ao soltar', (t) async {
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.accounts));
    await t.pumpAndSettle();
    final list = find.byType(CustomScrollView).first;
    double visible() => t.getRect(find.byType(FilterTabs)).bottom.clamp(0, 999);
    final shown = visible();
    await t.fling(list, const Offset(0, -2000), 3000);
    await t.pumpAndSettle();
    expect(visible(), 0);
    final gesture = await t.startGesture(t.getCenter(list));
    await gesture.moveBy(const Offset(0, 30));
    await t.pump(const Duration(milliseconds: 16));
    await gesture.moveBy(const Offset(0, 20));
    await t.pump(const Duration(milliseconds: 16));
    expect(visible(), inExclusiveRange(0, shown));
    await gesture.up();
    await t.pump(const Duration(milliseconds: 60));
    expect(visible(), lessThan(shown));
    await t.pumpAndSettle();
    expect(visible(), shown);
  });

  testWidgets('Roda do mouse para cima também traz o cabeçalho', (t) async {
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.accounts));
    await t.pumpAndSettle();
    final list = find.byType(CustomScrollView).first;
    final shown = t.getRect(find.byType(FilterTabs)).bottom;
    double visible() => t.getRect(find.byType(FilterTabs)).bottom.clamp(0, 999);

    await t.fling(list, const Offset(0, -2000), 3000);
    await t.pumpAndSettle();
    expect(visible(), 0);
    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    t.binding.handlePointerEvent(pointer.hover(t.getCenter(list)));
    t.binding.handlePointerEvent(pointer.scroll(const Offset(0, -20)));
    await t.pumpAndSettle();
    expect(visible(), shown);
  });
}
