import 'package:flutter/services.dart';

import 'package:soma/main.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/features/finance/domain/dates.dart';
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
        if (index < 3) {
          expect(find.byType(TitleHeader), findsOneWidget);
          expect(find.text(S.newEntry), findsOneWidget);
          expect(find.byKey(const ValueKey('sheet')), findsNothing);
          expect(find.byType(TabBarMenu), findsNothing);
        } else {
          final barriers = t.widgetList<ModalBarrier>(
            find.byType(ModalBarrier),
          );
          expect(
            barriers.map((b) => b.color),
            contains(const Color(0x99000000)),
          );
        }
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
          expect(find.text('0,42'), findsOneWidget);
        }
      }
    },
  );
  testWidgets('Parcelas opcionais e campos abertos sem ativar lembrete', (
    t,
  ) async {
    await t.pumpWidget(Soma(store));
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
    await t.tap(find.byTooltip(S.tabs[1]));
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
    expect(t.widget<TabBarMenu>(find.byType(TabBarMenu)).tab, 1);
  });

  testWidgets(
    'Novo lançamento mantém os dados ao trocar de tipo e escolher opções',
    (t) async {
      await t.pumpWidget(Soma(store));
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
      expect(accent(), InkTone.red);
      await t.enterText(find.byKey(const ValueKey(S.name)), 'Exemplo');
      await t.tap(find.text(S.income));
      await t.pumpAndSettle();
      expect(accent(), InkTone.green);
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
