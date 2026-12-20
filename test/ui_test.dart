import 'package:flutter/services.dart';

import 'package:soma/main.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/features/finance/domain/dates.dart';
import 'package:flutter/material.dart';
import 'package:soma/features/shopping/cart.dart';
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
      for (final (name, glyph) in [
        for (final (i, name) in S.views.indexed) (name, Symbols.views[i]),
        (S.filters.first, Symbols.planned),
        (S.tabs[3], Symbols.cart),
        for (final (i, name) in S.modes.indexed)
          (name, Symbols.calculations[i]),
      ]) {
        await t.tap(find.byTooltip(S.menu));
        await t.pumpAndSettle();
        final target = find.descendant(
          of: find.byType(NavigationItem),
          matching: find.byTooltip(name),
        );
        await t.ensureVisible(target);
        await t.pumpAndSettle();
        await t.tap(target);
        await t.pumpAndSettle();
        expect(find.byType(NavigationItem), findsNothing);
        final marks = find.descendant(
          of: find.byType(TabBarMenu),
          matching: find.byType(Mark),
        );
        expect(marks, findsOneWidget);
        expect(t.widget<Mark>(marks).glyph, glyph);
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
    });
  }
  testWidgets('Menu encaixa nas laterais e guarda a altura escolhida', (
    t,
  ) async {
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    final button = find.byTooltip(S.menu);
    final close = find.byTooltip(S.close);
    final screen = t.getRect(find.byType(Scaffold).first);
    final target = Offset(screen.width * .23, screen.height * .35);
    await t.drag(button, target - t.getCenter(button));
    await t.pumpAndSettle();
    expect(t.getRect(button).left, Gap.l);
    expect(t.getCenter(button).dy, closeTo(target.dy, .1));
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    expect(t.getRect(button).left, Gap.l);
    expect(t.getCenter(button).dy, closeTo(target.dy, .1));
    await t.tap(button);
    await t.pumpAndSettle();
    expect(t.getRect(close).left, Gap.l);
    expect(t.getCenter(close).dy, closeTo(target.dy, .1));
    await t.drag(close, Offset(screen.width * .7, -80));
    await t.pumpAndSettle();
    expect(t.getRect(close).right, screen.right - Gap.l);
    expect(t.getCenter(close).dy, closeTo(target.dy - 80, .1));
    await t.tap(close);
    await t.pumpAndSettle();
    expect(t.getRect(button).right, screen.right - Gap.l);
    await t.drag(button, const Offset(0, -500));
    await t.pumpAndSettle();
    expect(t.getRect(button).top, Gap.l);
    expect(t.getRect(button).right, screen.right - Gap.l);
  });

  testWidgets('Menu flutua sem reduzir ou deslocar o botão Salvar', (t) async {
    await t.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    expect(
      t.widget<Scaffold>(find.byType(Scaffold).first).bottomNavigationBar,
      isNull,
    );
    final menu = find.byTooltip(S.menu);
    await t.tap(menu);
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.newEntry));
    await t.pumpAndSettle();
    final save = find.byType(SaveButton);
    final original = t.getRect(save);
    expect(original.width, 390 - Pad.page.horizontal);
    expect(original.center.dx, 195);
    await t.drag(menu, const Offset(-300, -200));
    await t.pumpAndSettle();
    expect(t.getRect(menu).left, Gap.l);
    expect(t.getRect(save), original);
  });

  testWidgets('Menu flutuante à direita e criação em Lançamentos', (t) async {
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    final screen = t.getRect(find.byType(Scaffold).first);
    final button = find.byTooltip(S.menu);
    void expectRoundButton(Finder target) {
      final surface = find
          .ancestor(of: target, matching: find.byType(Material))
          .first;
      expect(t.widget<Material>(surface).shape, isA<CircleBorder>());
    }

    expectRoundButton(button);
    expect(screen.right - t.getRect(button).right, 16);
    expect(screen.bottom - t.getRect(button).bottom, 16);
    expect(find.byType(NavigationItem), findsNothing);
    await t.tap(button);
    await t.pumpAndSettle();
    expectRoundButton(find.byTooltip(S.close));
    expect(find.byType(NavigationItem), findsNWidgets(14));
    final tiles = find.descendant(
      of: find.byType(NavigationItem),
      matching: find.byType(Ink),
    );
    for (var i = 0; i < 4; i++) {
      final decoration = t.widget<Ink>(tiles.at(i)).decoration as BoxDecoration;
      expect(decoration.shape, BoxShape.rectangle);
      expect(decoration.borderRadius, isNotNull);
      final rect = t.getRect(tiles.at(i));
      expect(rect.width, rect.height);
      expect(rect.top, t.getRect(tiles.first).top);
      if (i > 0) expect(rect.left - t.getRect(tiles.at(i - 1)).right, Gap.l);
    }
    expect(t.getRect(tiles.at(4)).left, t.getRect(tiles.first).left);
    await t.tap(find.byTooltip(S.close));
    await t.pumpAndSettle();
    expect(find.byType(NavigationItem), findsNothing);
    await t.tap(find.byTooltip(S.menu));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.tabs[2]));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.menu));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.newEntry));
    await t.pumpAndSettle();
    expect(find.byType(TitleHeader), findsOneWidget);
    expect(find.text(S.newShort), findsOneWidget);
    expect(find.byKey(const ValueKey('sheet')), findsNothing);
    expect(find.byTooltip(S.menu), findsOneWidget);
    await t.tap(find.byTooltip(S.menu));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.views.last));
    await t.pumpAndSettle();
    expect(find.byType(TitleHeader), findsNothing);
    expect(t.widget<TabBarMenu>(find.byType(TabBarMenu)).tab, 1);
    await t.tap(find.byTooltip(S.settings));
    await t.pumpAndSettle();
    expect(find.byTooltip(S.menu), findsOneWidget);
    await t.tap(find.byTooltip(S.menu));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.filters.first));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('sheet')), findsNothing);
    expect(t.widget<TabBarMenu>(find.byType(TabBarMenu)).tab, 2);
  });
  testWidgets('Parcelas opcionais e campos abertos sem ativar lembrete', (
    t,
  ) async {
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.menu));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.tabs[2]));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.menu));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.newEntry));
    await t.pumpAndSettle();
    for (final name in [S.name, S.amount, S.date]) {
      expect(find.text('$name *'), findsOneWidget);
    }
    final frequency = find.text('${S.repeat} *');
    expect(frequency, findsOneWidget);
    expect(
      t.getTopLeft(frequency).dy,
      lessThan(t.getTopLeft(find.text('${S.date} *')).dy),
    );
    expect(find.text(S.parts), findsNothing);
    expect(find.text(S.bank), findsOneWidget);
    expect(find.text(S.noReminder), findsOneWidget);
    expect(find.text(S.reminder), findsOneWidget);
    expect(find.byType(ExpansionTile), findsNothing);
    final save = find.byType(SaveButton);
    final position = t.getRect(save);
    expect(t.widget<SaveButton>(save).onPressed, isNull);
    expect(find.byType(SwitchListTile), findsNothing);
    await t.enterText(find.byKey(const ValueKey(S.name)), 'Compra');
    await t.enterText(find.byKey(const ValueKey(S.amount)), '0,00');
    await t.pumpAndSettle();
    expect(t.widget<SaveButton>(save).onPressed, isNull);
    expect(find.text(S.positiveMoney), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey(S.amount)), '30,00');
    await t.tap(find.text(S.frequencies[Frequency.monthly.index]));
    await t.pumpAndSettle();
    await t.tap(
      find.descendant(
        of: find.byKey(const ValueKey('sheet')),
        matching: find.text(S.frequencies[Frequency.installment.index]),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text(S.parts), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey(S.parts)), '121');
    await t.pumpAndSettle();
    expect(t.widget<SaveButton>(save).onPressed, isNull);
    await t.enterText(find.byKey(const ValueKey(S.parts)), '3');
    await t.pumpAndSettle();
    await t.ensureVisible(find.text(S.noReminder));
    await t.pumpAndSettle();
    expect(t.getRect(save), position);
    expect(t.widget<SaveButton>(save).onPressed, isNotNull);
    await t.pumpAndSettle();
    await t.ensureVisible(find.text(S.save));
    await t.pumpAndSettle();
    await t.tap(find.text(S.save));
    await t.pumpAndSettle();
    final series = store.book.series.single;
    expect(series.end, 3);
    expect(series.at(0)!.bill.amount, 1000);
    expect(series.base.reminder, isNull);
  });

  testWidgets('Salvar na página de lançamento retorna à aba de origem', (
    t,
  ) async {
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.menu));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.views.last));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.menu));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.tabs[2]));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.menu));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.newEntry));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey(S.name)), 'Transporte');
    await t.enterText(find.byKey(const ValueKey(S.amount)), '12,50');
    final dateField = find.descendant(
      of: find.byType(DateField),
      matching: find.byType(TextFormField),
    );
    await t.enterText(dateField, '29022027');
    await t.pumpAndSettle();
    expect(t.widget<SaveButton>(find.byType(SaveButton)).onPressed, isNull);
    expect(find.text(S.invalidDate), findsOneWidget);
    expect(store.book.series, isEmpty);
    await t.enterText(dateField, '29/02/2028');
    await t.pumpAndSettle();
    await t.ensureVisible(find.text(S.save));
    await t.pumpAndSettle();
    await t.tap(find.text(S.save));
    await t.pumpAndSettle();
    expect(store.book.series.single.base.amount, 1250);
    expect(store.book.series.single.base.due, DateTime(2028, 2, 29));
    expect(t.widget<TabBarMenu>(find.byType(TabBarMenu)).tab, 2);
  });

  testWidgets(
    'Novo lançamento mantém os dados ao trocar de tipo e escolher opções',
    (t) async {
      await t.pumpWidget(Soma(store));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip(S.menu));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip(S.tabs[2]));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip(S.menu));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip(S.newEntry));
      await t.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(TitleHeader),
          matching: find.byType(IconButton),
        ),
        findsNothing,
      );
      Color accent() =>
          Theme.of(t.element(find.text(S.save))).colorScheme.primary;
      expect(accent(), InkTone.blue);
      await t.enterText(find.byKey(const ValueKey(S.name)), 'Exemplo');
      await t.tap(find.text(S.income));
      await t.pumpAndSettle();
      expect(accent(), InkTone.blue);
      expect(find.text('Exemplo'), findsOneWidget);
      await t.tap(find.text(S.frequencies[5]));
      await t.pumpAndSettle();
      final panel = find.byKey(const ValueKey('sheet'));
      for (final option in S.frequencies) {
        if (option == S.frequencies[Frequency.installment.index]) continue;
        expect(
          find.descendant(of: panel, matching: find.text(option)),
          findsOneWidget,
        );
      }
      await t.tap(
        find.descendant(of: panel, matching: find.text(S.frequencies[1])),
      );
      await t.pumpAndSettle();
      expect(panel, findsNothing);
      expect(find.text(S.frequencies[1]), findsOneWidget);
      await t.ensureVisible(find.text(S.none));
      await t.pumpAndSettle();
      await t.tap(find.text(S.none));
      await t.pumpAndSettle();
      await t.tap(find.text('Salário'));
      await t.pumpAndSettle();
      expect(find.text('Salário'), findsOneWidget);
      final dateField = find.descendant(
        of: find.byType(DateField),
        matching: find.byType(TextFormField),
      );
      await t.ensureVisible(dateField);
      await t.pumpAndSettle();
      await t.tap(dateField);
      await t.pumpAndSettle();
      expect(find.byType(CalendarDatePicker), findsNothing);
      expect(panel, findsNothing);
      await t.enterText(dateField, '29022028');
      await t.pumpAndSettle();
      expect(find.text('29/02/2028'), findsOneWidget);
      await t.ensureVisible(find.text(S.expense));
      await t.pumpAndSettle();
      await t.tap(find.text(S.expense));
      await t.pumpAndSettle();
      expect(find.text('29/02/2028'), findsOneWidget);
      await t.ensureVisible(find.text(S.income));
      await t.pumpAndSettle();
      await t.tap(find.text(S.income));
      await t.pumpAndSettle();
      Future<void> tapVisible(String value) async {
        final target = find.text(value);
        await t.ensureVisible(target);
        await t.pumpAndSettle();
        await t.tap(target);
        await t.pumpAndSettle();
      }

      expect(find.byType(ExpandableSection), findsNothing);
      expect(find.text(S.reminder), findsOneWidget);
      expect(find.text(S.noReminder), findsOneWidget);
      await tapVisible('BRL Brasil');
      await tapVisible('USD Estados Unidos');
      expect(find.text('USD Estados Unidos'), findsOneWidget);
      expect(find.text(S.method), findsOneWidget);
      await tapVisible(S.noReminder);
      expect(panel, findsOneWidget);
      await tapVisible(S.previousDay);
      await tapVisible(S.confirm);
      expect(panel, findsNothing);
      expect(find.text(S.noReminder), findsNothing);
      expect(find.text('Exemplo'), findsOneWidget);
    },
  );
  testWidgets('Cancelar lançamento sem gravar', (t) async {
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.menu));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.tabs[2]));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.menu));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.newEntry));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey(S.name)), 'Teste');
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(store.book.series, isEmpty);
  });
  testWidgets('Carrinho guarda itens e despesas só localmente', (t) async {
    final carts = CartStore();
    await t.pumpWidget(Soma(store, carts: carts));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.menu));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byTooltip(S.newCart));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.newCart));
    await t.pumpAndSettle();
    expect(find.byTooltip(S.settings), findsNothing);
    await t.enterText(find.byKey(const ValueKey(S.cartName)), 'Mercado');
    await t.enterText(find.byKey(const ValueKey(S.initialBudget)), '100,00');
    await t.tap(find.text(S.save));
    await t.pumpAndSettle();
    await t.tap(find.text(S.addItem));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey(S.itemName)), 'Arroz');
    await t.enterText(find.byKey(const ValueKey(S.quantity)), '2');
    await t.enterText(find.byKey(const ValueKey(S.unitPrice)), '3,50');
    await t.tap(find.text(S.save));
    await t.pumpAndSettle();
    expect(find.text('Arroz'), findsOneWidget);
    expect(carts.carts.single.balance, 9300);
    expect(store.book.series, isEmpty);
  });
}
