import 'dart:io';
import 'dart:convert';

import 'package:soma/features/home/balance.dart';
import 'package:soma/features/shopping/page.dart';
import 'package:soma/features/calendar/calendar.dart';
import 'package:soma/features/calculators/page.dart';
import 'package:flutter/services.dart';

import 'package:soma/features/settings/settings_page.dart';
import 'package:soma/main.dart';
import 'package:soma/features/finance/domain/ledger.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/features/finance/domain/dates.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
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
  testWidgets('Estado vazio único e centralizado nos filtros de lançamentos', (
    t,
  ) async {
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.accounts));
    await t.pumpAndSettle();
    for (final title in S.filters) {
      await t.tap(find.text(title.toUpperCase()));
      await t.pumpAndSettle();
      final empty = find.byType(EmptyState);
      expect(empty, findsOneWidget);
      expect(find.text(S.emptyState), findsOneWidget);
      final tabs = t.getRect(find.byType(FilterTabs));
      final menu = t.getRect(find.byType(TabBarMenu));
      final center = t.getCenter(empty);
      expect(center.dx, closeTo(tabs.center.dx, 1));
      expect(center.dy, closeTo((tabs.bottom + menu.top) / 2, Gap.s));
    }
  });
  testWidgets('Calculadoras alinha o título com Lançamentos e Carrinhos', (
    t,
  ) async {
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    Future<Offset> position(String title) async {
      await t.tap(find.byTooltip(title));
      await t.pumpAndSettle();
      return t.getTopLeft(find.text(title));
    }

    final entries = await position(S.accounts);
    expect(await position(S.tabs[3]), entries);
    expect(await position(S.tools), entries);
    expect(find.byTooltip(S.settings), findsOneWidget);
  });

  testWidgets('Busca abre calendário e encontra vencimentos recorrentes', (
    t,
  ) async {
    store.book.series.add(
      Series(
        Bill('Aluguel', 10000, DateTime(2024, 1, 8)),
        frequency: Frequency.monthly,
      ),
    );
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'lancamento fevereiro 2026');
    await t.pumpAndSettle();
    expect(find.text('Aluguel'), findsOneWidget);
    expect(find.textContaining('08/02/2026'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'calendario 08/02/2026');
    await t.pumpAndSettle();
    await t.tap(find.text('08/02/2026'));
    await t.pumpAndSettle();
    final calendar = t.widget<Calendar>(find.byType(Calendar));
    expect(calendar.selected, DateTime(2026, 2, 8));
    expect(calendar.from, calendar.selected);
  });

  testWidgets('Busca abre uma simulação salva pelo nome', (t) async {
    const id = 'simulation/BRL/1';
    await store.box.put(
      id,
      jsonEncode({
        'id': id,
        'name': 'Apartamento Centro',
        'principalAmount': 100000,
        'installmentAmount': 11000,
        'installmentCount': 10,
        'updatedAt': '2026-01-01T00:00:00Z',
        'inputs': {'principal': '1000', 'count': '10', 'rate': '1'},
      }),
    );
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'calculadora apartamento');
    await t.pumpAndSettle();
    await t.tap(find.text('Apartamento Centro'));
    await t.pumpAndSettle();
    expect(t.widget<CalculatorForm>(find.byType(CalculatorForm)).mode, 1);
  });

  testWidgets('Busca global encontra registros e abre o carrinho do item', (
    t,
  ) async {
    store.book.series.add(Series(Bill('Condomínio', 10000, DateTime(2019))));
    final carts = CartStore()
      ..carts.addAll([
        Cart('Feira'),
        Cart('Mercado', items: [CartLine('Café', 1, 500)]),
      ]);
    await t.pumpWidget(Soma(store, carts: carts));
    await t.pumpAndSettle();
    Future<void> search(String query) async {
      await t.enterText(find.byType(TextField), query);
      await t.pumpAndSettle();
    }

    await search('CONDOMINIO');
    expect(find.text('Condomínio'), findsOneWidget);
    await search('zzzzzz');
    expect(find.text(S.emptyState), findsOneWidget);
    await t.tap(find.byTooltip(S.clearSearch));
    await t.pumpAndSettle();
    expect(find.text(S.emptyState), findsNothing);
    await search('carrinho');
    expect(find.text('Feira'), findsOneWidget);
    await search('carrinho mercado cafe');
    await t.tap(find.text('Café'));
    await t.pumpAndSettle();
    expect(
      t
          .state<ShoppingState>(find.byType(Shopping, skipOffstage: false))
          .current
          ?.name,
      'Mercado',
    );
    expect(find.text('Café'), findsOneWidget);
  });

  testWidgets(
    'Alternar abas conserva lançamento, calculadora e carrinho em edição',
    (t) async {
      await t.pumpWidget(Soma(store));
      await t.pumpAndSettle();
      Future<void> tap(String label) async {
        final target = find.byTooltip(label);
        await t.ensureVisible(target);
        await t.pumpAndSettle();
        await t.tap(target);
        await t.pumpAndSettle();
      }

      await tap(S.accounts);
      await t.tap(find.text(S.create.toUpperCase()));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const ValueKey(S.name)), 'Aluguel');
      await tap(S.tabs[4]);
      expect(find.byType(EditableText), findsNothing);
      expect(find.byTooltip(S.settings), findsOneWidget);
      for (final title in S.modes) {
        await t.ensureVisible(find.text(title));
        await t.pumpAndSettle();
        await t.tap(find.text(title));
        await t.pumpAndSettle();
        expect(find.byType(EditableText), findsWidgets);
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
        expect(find.byType(EditableText), findsNothing);
      }
      await t.ensureVisible(find.text(S.modes.first));
      await t.pumpAndSettle();
      await t.tap(find.text(S.modes.first));
      await t.pumpAndSettle();
      final first = find.byType(EditableText).first;
      await t.enterText(first, '123');
      final price = t.widget<EditableText>(first).controller.text;
      expect(price, isNotEmpty);
      await tap(S.close);
      await t.tap(find.text(S.modes[1]));
      await t.pumpAndSettle();
      await tap(S.close);
      await t.tap(find.text(S.modes.first));
      await t.pumpAndSettle();
      expect(t.widget<EditableText>(first).controller.text, price);
      await tap(S.tabs[3]);
      await t.tap(find.text(S.create.toUpperCase()));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const ValueKey(S.cartName)), 'Feira');
      await tap(S.tabs[0]);
      await tap(S.accounts);
      expect(find.text('Aluguel'), findsOneWidget);
      await tap(S.tabs[4]);
      expect(t.widget<EditableText>(first).controller.text, price);
      await tap(S.tabs[3]);
      expect(find.text('Feira'), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('Feira'), findsNothing);
      await tap(S.accounts);
      expect(find.text('Aluguel'), findsOneWidget);
    },
  );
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
      expect(theme.scaffoldBackgroundColor, const Color(0xFF131F28));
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
      expect(menu.shape, isA<Border>());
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
      expect(find.byType(Balance), findsOneWidget);
      for (final (name, index) in [
        (S.tabs[1], 1),
        (S.filters.first, 2),
        (S.tabs[3], 3),
        for (final name in S.modes) (name, 4),
      ]) {
        await t.tap(find.byTooltip(index == 2 ? S.accounts : S.tabs[index]));
        await t.pumpAndSettle();
        if (index != 3 && index != 1) {
          final target = find.text(index <= 2 ? name.toUpperCase() : name);
          await t.ensureVisible(target);
          await t.pumpAndSettle();
          await t.tap(target);
          await t.pumpAndSettle();
        }
        expect(t.widget<TabBarMenu>(find.byType(TabBarMenu)).tab, index);
        if (index == 4) {
          expect(find.byTooltip(S.settings), findsOneWidget);
          final close = find.byTooltip(S.close);
          expect(
            t.getCenter(close).dx,
            lessThan(t.getTopLeft(find.text(name)).dx),
          );
          await t.tap(close);
          await t.pumpAndSettle();
          expect(find.text(S.tools), findsOneWidget);
        }
      }
      await t.tap(find.byTooltip(S.tabs[0]));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byTooltip(S.settings));
      await t.tap(find.byTooltip(S.settings));
      await t.pumpAndSettle();
      expect(find.text('Aparência'), findsNothing);
      expect(find.text(S.currentCurrency), findsWidgets);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(
        Theme.of(t.element(find.byType(Scaffold).first)).brightness,
        Brightness.dark,
      );
    });
  }
  testWidgets('Barra fixa de ponta a ponta com seis atalhos', (t) async {
    await t.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    final bar = find.byType(TabBarMenu);
    final rect = t.getRect(bar);
    expect(rect.width, 390);
    expect(rect.bottom, 844);
    final buttons = find.descendant(of: bar, matching: find.byType(IconButton));
    expect(buttons, findsNWidgets(6));
    for (final (i, index) in [0, 2, 1, 3, 4, 5].indexed) {
      await t.tap(buttons.at(i));
      await t.pumpAndSettle();
      expect(t.widget<TabBarMenu>(bar).tab, index);
      expect(t.getRect(bar), rect);
    }
    await t.tap(find.byTooltip(S.accounts));
    await t.pumpAndSettle();
    await t.tap(find.text(S.create.toUpperCase()));
    await t.pumpAndSettle();
    final save = t.getRect(find.byType(SaveButton));
    expect(save.width, 390 - Pad.page.horizontal);
    expect(save.bottom, lessThanOrEqualTo(rect.top));
  });

  testWidgets('Configurações preserva o lançamento em edição', (t) async {
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.accounts));
    await t.pumpAndSettle();
    await t.tap(find.text(S.create.toUpperCase()));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey(S.name)), 'Rascunho');
    await t.tap(find.byTooltip(S.settings));
    await t.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    await t.tap(find.byTooltip(S.settings));
    await t.pumpAndSettle();
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('Rascunho'), findsOneWidget);
  });
  testWidgets('Sexto botão abre Configurações diretamente', (t) async {
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    expect(find.byTooltip(S.menu), findsNothing);
    final buttons = find.descendant(
      of: find.byType(TabBarMenu),
      matching: find.byType(IconButton),
    );
    expect(
      find.descendant(
        of: buttons.at(5),
        matching: find.byWidgetPredicate(
          (w) =>
              w is SvgPicture &&
              (w.bytesLoader as SvgAssetLoader).assetName == Symbols.tabs[5],
        ),
      ),
      findsOneWidget,
    );
    await t.tap(buttons.at(5));
    await t.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.text('Termos de uso'), findsOneWidget);
    expect(find.text(S.privacy), findsOneWidget);
    await t.tap(find.text(S.currentCurrency));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('sheet')), findsOneWidget);
    expect(find.text(S.searchCurrencies), findsOneWidget);
    await t.enterText(find.byType(TextField), 'USD');
    await t.pumpAndSettle();
    await t.tap(find.text('USD Estados Unidos'));
    await t.pumpAndSettle();
    expect(store.box.get('currency'), 'USD');
    expect(find.byKey(const ValueKey('sheet')), findsNothing);
    for (final (slug, title, heading) in [
      ('terms', 'Termos de uso', '1. Sobre o Soma'),
      ('policy', S.privacy, '1. Quem somos'),
    ]) {
      final bundle = t.binding.defaultBinaryMessenger;
      bundle.setMockMessageHandler('flutter/assets', (data) async {
        final path = utf8.decode(
          data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        );
        if (path != 'assets/legal/$slug.html') return null;
        return ByteData.sublistView(File(path).readAsBytesSync());
      });
      await t.ensureVisible(find.text(title));
      await t.pumpAndSettle();
      await t.tap(find.text(title));
      await t.pumpAndSettle();
      expect(find.widgetWithText(CloseHeader, title), findsOneWidget);
      expect(find.text(heading), findsOneWidget);
      bundle.setMockMessageHandler('flutter/assets', null);
      await t.tap(find.byTooltip(S.close));
      await t.pumpAndSettle();
    }
    await t.ensureVisible(find.text('Info'));
    await t.pumpAndSettle();
    await t.tap(find.text('Info'));
    await t.pumpAndSettle();
    expect(find.text('Sobre o app'), findsOneWidget);
    expect(find.widgetWithText(CloseHeader, 'Info'), findsOneWidget);
    await t.tap(find.byTooltip(S.close));
    await t.pumpAndSettle();
    expect(find.text('Conta'), findsOneWidget);
    expect(find.text('Preferências'), findsOneWidget);
    expect(find.text('Suporte'), findsOneWidget);
    expect(find.widgetWithText(PageHeader, S.settings), findsOneWidget);
    expect(find.text('PRONTO'), findsNothing);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(SettingsPage), findsNothing);
  });
  testWidgets('Parcelas opcionais e campos abertos sem ativar lembrete', (
    t,
  ) async {
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byTooltip(S.accounts));
    await t.tap(find.byTooltip(S.accounts));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text(S.create.toUpperCase()));
    await t.tap(find.text(S.create.toUpperCase()));
    await t.pumpAndSettle();
    for (final name in [S.name, S.date]) {
      expect(find.text('$name *'), findsOneWidget);
    }
    expect(find.text(S.amount), findsOneWidget);
    expect(find.text('${S.amount} *'), findsNothing);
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
    expect(t.widget<SaveButton>(save).onPressed, isNotNull);
    expect(find.text(S.positiveMoney), findsNothing);
    await t.enterText(find.byKey(const ValueKey(S.amount)), '30,00');
    await t.ensureVisible(find.text(S.frequencies[Frequency.monthly.index]));
    await t.pumpAndSettle();
    await t.tap(find.text(S.frequencies[Frequency.monthly.index]));
    await t.pumpAndSettle();
    final installment = find.descendant(
      of: find.byKey(const ValueKey('sheet')),
      matching: find.text(S.frequencies[Frequency.installment.index]),
    );
    await t.ensureVisible(installment);
    await t.pumpAndSettle();
    await t.tap(installment);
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
    await t.tap(find.byTooltip(S.dates));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byTooltip(S.accounts));
    await t.tap(find.byTooltip(S.accounts));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text(S.create.toUpperCase()));
    await t.tap(find.text(S.create.toUpperCase()));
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
      await t.ensureVisible(find.byTooltip(S.accounts));
      await t.tap(find.byTooltip(S.accounts));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text(S.create.toUpperCase()));
      await t.tap(find.text(S.create.toUpperCase()));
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
      await t.ensureVisible(find.text(S.frequencies[5]));
      await t.pumpAndSettle();
      await t.tap(find.text(S.frequencies[5]));
      await t.pumpAndSettle();
      final panel = find.byKey(const ValueKey('sheet'));
      for (final option in S.frequencies) {
        if (option == S.frequencies[Frequency.installment.index] ||
            option == S.frequencies[Frequency.custom.index]) {
          expect(
            find.descendant(of: panel, matching: find.text(option)),
            findsNothing,
          );
          continue;
        }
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
    await t.ensureVisible(find.byTooltip(S.accounts));
    await t.tap(find.byTooltip(S.accounts));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text(S.create.toUpperCase()));
    await t.tap(find.text(S.create.toUpperCase()));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey(S.name)), 'Teste');
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(store.book.series, isEmpty);
  });
  testWidgets('Carrinho guarda itens e despesas só localmente', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(400, 850);
    addTearDown(t.view.reset);
    final carts = CartStore();
    await t.pumpWidget(Soma(store, carts: carts));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.tabs[3]));
    await t.pumpAndSettle();
    await t.tap(find.text(S.create.toUpperCase()));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey(S.cartName)), 'Mercado');
    await t.enterText(find.byKey(const ValueKey(S.initialBudget)), '100,00');
    await t.tap(find.text(S.save));
    await t.pumpAndSettle();

    await t.ensureVisible(find.byKey(const ValueKey(S.itemName)));
    await t.tap(find.byKey(const ValueKey(S.itemName)));
    await t.pumpAndSettle();
    for (final k in 'Arroz'.split('')) {
      final key = find.descendant(
        of: find.byType(LetterKeypad),
        matching: find.text(k),
      );
      await t.ensureVisible(key);
      await t.pumpAndSettle();
      await t.tap(key);
      await t.pumpAndSettle();
    }
    for (final (field, value) in [(S.quantity, '2'), (S.unitPrice, '3,50')]) {
      await t.ensureVisible(find.byKey(ValueKey(field)));
      await t.pumpAndSettle();
      await t.tap(find.byKey(ValueKey(field)));
      await t.pumpAndSettle();
      for (final k in value.split('')) {
        final key = find.descendant(
          of: find.byType(NumericKeypad),
          matching: find.text(k),
        );
        await t.ensureVisible(key);
        await t.pumpAndSettle();
        await t.tap(key);
        await t.pumpAndSettle();
      }
    }
    await t.ensureVisible(find.byTooltip(S.addItem));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.addItem));
    await t.pumpAndSettle();
    expect(find.text('Arroz'), findsOneWidget);
    expect(carts.carts.single.balance, 9300);
    expect(store.book.series, isEmpty);
  });
}
