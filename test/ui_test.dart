
import 'package:flutter/services.dart';

import 'package:soma/main.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  late Store store;
  setUp(() async {
    store = Store(await Hive.openBox<String>('temp', bytes: Uint8List(0)));
  });
  tearDown(() async {
    await Hive.close();
  });
  testWidgets('Barras acompanham o fundo e o contraste do tema', (t) async {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      await store.box.put('theme', mode.name);
      await t.pumpWidget(Soma(store, key: ValueKey(mode)));
      await t.pumpAndSettle();
      final dark = mode == ThemeMode.dark;
      final icons = dark ? Brightness.light : Brightness.dark;
      final style = SystemChrome.latestStyle!;
      expect(style.statusBarIconBrightness, icons);
      expect(style.systemNavigationBarIconBrightness, icons);
      expect(style.systemNavigationBarColor, InkTone.transparent);
      expect(style.statusBarColor, InkTone.transparent);
      expect(style.systemNavigationBarContrastEnforced, false);
      final menu = t.widget<Material>(
        find
            .descendant(
              of: find.byType(TabBarMenu),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(menu.color, dark ? InkTone.night : InkTone.canvas);
    }
  });
  for (final size in [const Size(320, 640), const Size(720, 1000)]) {
    testWidgets('Abas e temas em $size', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      t.platformDispatcher.textScaleFactorTestValue = size.width < 400
          ? 1.4
          : 1;
      addTearDown(() {
        t.view.resetPhysicalSize();
        t.view.resetDevicePixelRatio();
        t.platformDispatcher.clearTextScaleFactorTestValue();
      });
      await t.pumpWidget(Soma(store));
      await t.pumpAndSettle();
      expect(find.text(S.realized), findsOneWidget);
      for (final name in S.tabs.skip(1)) {
        await t.tap(find.text(name).last);
        await t.pumpAndSettle();
      }
      await t.tap(find.byTooltip(S.settings));
      await t.pumpAndSettle();
      await t.tap(find.text(S.themes.last));
      await t.pumpAndSettle();
      expect(
        Theme.of(t.element(find.byType(Scaffold).first)).brightness,
        Brightness.dark,
      );
      await t.tap(find.text(S.tabs.first));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip(S.assistant));
      await t.pumpAndSettle();
      expect(find.text(S.question), findsOneWidget);
    });
  }
  testWidgets('Cancelar lançamento e carrinho sem gravar', (t) async {
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    await t.tap(find.text(S.newButton));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey(S.name)), 'Teste');
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(store.book.series, isEmpty);
    await t.tap(find.text(S.tabs[3]));
    await t.pumpAndSettle();
    await t.tap(find.text(S.addItem));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey(S.unitPrice)), '3,50');
    await t.tap(find.text(S.save));
    await t.pumpAndSettle();
    await t.tap(find.text(S.finish));
    await t.pumpAndSettle();
    expect(find.text('3,50'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text(S.finish), findsOneWidget);
    expect(store.book.series, isEmpty);
  });
}
