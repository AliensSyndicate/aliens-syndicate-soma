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
  testWidgets('Fundo único ignora a preferência antiga e o tema do sistema', (
    t,
  ) async {
    await store.box.put('theme', 'light');
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
    for (final mode in Brightness.values) {
      t.platformDispatcher.platformBrightnessTestValue = mode;
      await t.pumpWidget(Soma(store));
      await t.pumpAndSettle();
      final theme = Theme.of(t.element(find.byType(Scaffold).first));
      expect(theme.scaffoldBackgroundColor, const Color(0xFF131F24));
      expect(theme.bottomSheetTheme.modalBackgroundColor, InkTone.canvas);
      expect(theme.dialogTheme.backgroundColor, InkTone.canvas);
      const icons = Brightness.light;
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
      expect(menu.type, MaterialType.transparency);
    }
  });
  for (final size in [const Size(320, 640), const Size(720, 1000)]) {
    testWidgets('Abas e configurações em $size', (t) async {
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
      for (var i = 0; i < S.tabs.length; i++) {
        final rect = t.getRect(find.byType(NavigationItem).at(i));
        expect(rect.size, t.getSize(find.byType(CreateButton)));
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(
          rect.right,
          lessThanOrEqualTo(t.getRect(find.byType(CreateButton)).left),
        );
      }
      for (final name in S.tabs.skip(1)) {
        await t.tap(find.byTooltip(name));
        await t.pumpAndSettle();
      }
      await t.tap(find.byTooltip(S.settings));
      await t.pumpAndSettle();
      expect(find.text('Aparência'), findsNothing);
      expect(find.text(S.currency), findsWidgets);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(
        Theme.of(t.element(find.byType(Scaffold).first)).brightness,
        Brightness.dark,
      );
      await t.tap(find.byTooltip(S.tabs.first));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip(S.assistant));
      await t.pumpAndSettle();
      expect(find.text(S.question), findsOneWidget);
    });
  }
  testWidgets(
    'Menu centralizado com espaçamento de 16 e criação contextual nas cinco abas',
    (t) async {
      await t.pumpWidget(Soma(store));
      await t.pumpAndSettle();
      final screen = t.getRect(find.byType(Scaffold).first);
      final button = t.getRect(find.byType(CreateButton));
      expect(screen.right - button.right, greaterThanOrEqualTo(16));
      expect(button.width, button.height);
      final capsule = find.descendant(
        of: find.byType(TabBarMenu),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Material &&
              w.color == InkTone.panel &&
              w.borderRadius == Corners.pill,
        ),
      );
      expect(
        t.getRect(capsule).left - screen.left,
        screen.right - button.right,
      );
      final indicators = find.byType(NavigationItem);
      expect(indicators, findsNWidgets(S.tabs.length));
      for (var i = 0; i < S.tabs.length; i++) {
        expect(t.getSize(indicators.at(i)), button.size);
        final circle = t.widget<Container>(
          find
              .descendant(
                of: indicators.at(i),
                matching: find.byType(Container),
              )
              .first,
        );
        expect((circle.decoration! as BoxDecoration).shape, BoxShape.circle);
      }
      for (var i = 1; i < S.tabs.length; i++) {
        expect(
          t.getRect(indicators.at(i)).left -
              t.getRect(indicators.at(i - 1)).right,
          16,
        );
      }
      expect(button.left, t.getRect(capsule).right + Gap.l);
      final group = t.getRect(capsule);
      expect(screen.bottom - group.bottom, 16);
      expect(group.center.dy, button.center.dy);
      expect(button.top - group.top, 4);
      expect(group.bottom - button.bottom, 4);
      expect(t.getRect(indicators.first).left - group.left, 4);
      expect(group.right - t.getRect(indicators.last).right, 4);
      expect(
        t.widget<Scaffold>(find.byType(Scaffold).first).extendBody,
        isTrue,
      );
      for (final item in t.renderObjectList<RenderBox>(
        find.byType(NavigationItem),
      )) {
        final bounds = item.localToGlobal(Offset.zero) & item.size;
        expect(bounds.top, button.top);
        expect(bounds.bottom, button.bottom);
      }
      for (final (index, label) in S.tabs.indexed) {
        await t.tap(find.byTooltip(label));
        await t.pumpAndSettle();
        if (index == 4) {
          await t.enterText(find.byKey(const ValueKey(S.price)).first, '42');
          await t.pumpAndSettle();
        }
        await t.tap(find.byType(CreateButton));
        await t.pumpAndSettle();
        if (index == 4) {
          expect(find.text(S.newCalculation), findsOneWidget);
        } else {
          expect(
            find.byKey(ValueKey(index == 3 ? S.unitPrice : S.name)),
            findsOneWidget,
          );
        }
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
        if (index == 4) {
          expect(find.text('42'), findsOneWidget);
        }
      }
    },
  );
  testWidgets('Cancelar lançamento e carrinho sem gravar', (t) async {
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.newEntry));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey(S.name)), 'Teste');
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(store.book.series, isEmpty);
    await t.tap(find.byTooltip(S.tabs[3]));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.addItem));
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
