import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/calculators/calculations.dart';
import 'package:soma/features/calculators/copy.dart';
import 'package:soma/features/calculators/page.dart';
import 'package:soma/features/calculators/simulations.dart';

void main() {
  const p = Input.principal,
      n = Input.count,
      a = Input.payment,
      r = Input.rate,
      t = Input.total,
      u = Input.unit,
      o = Input.offer,
      c = Input.cash;
  for (final promo in [true, false]) {
    test('Comparação, campos dependentes e validação ($promo)', () {
      final unit = promo ? u : a;
      Comparison? run(Map<Input, num> v) => compare(v, promotion: promo);
      expect(run({}), isNull);
      expect(run({unit: 100, n: 10}), isNull);
      for (final price in [0, 900, 1000, 1100]) {
        final v = run({unit: 100, n: 10, if (promo) o: price else c: price})!;
        expect(v.difference, promo ? 1000 - price : price - 1000);
      }
      final example = run(
        promo ? {u: 100, t: 1000, o: 900} : {a: 11000, t: 110000, c: 100000},
      )!;
      expect(example.count, 10);
      expect(example.percent, 10);
      if (promo) {
        expect(example.promotionalUnit, 90);
        expect(example.unitDifference, 10);
      }
      expect(run({t: 101, n: 2, if (promo) o: 50 else c: 50})!.unit, 51);
      expect(run({t: 0, if (promo) o: 1 else c: 0})!.percent, isNull);
      for (final v in [
        {n: 0},
        {unit: -1},
        {unit: 2, t: 3},
        {unit: 3, n: 2, t: 5},
      ]) {
        expect(() => run(v), throwsArgumentError);
      }
    });
  }
  test('Price, taxas equivalentes e arredondamento', () {
    final f = simulate({p: 1000000, n: 24, a: 55000})!;
    expect(f.total, 1320000);
    expect(f.interest, 320000);
    expect(f.percent, 32);
    expect(simulate({p: f.principal, n: 24, r: f.monthly})!.payment, 55000);
    expect(simulate({a: 55000, n: 24, r: f.monthly})!.principal, 1000000);
    expect(simulate({p: f.principal, a: 55000, r: f.monthly})!.count, 24);
    expect(annualRate(.02), closeTo(.26824179, 1e-8));
    expect(monthlyRate(annualRate(.02)), closeTo(.02, 1e-12));
    for (final count in [2, 3, 120]) {
      final free = simulate({p: 10000, n: count, r: 0})!;
      expect(free.total, 10000);
      expect(free.interest, 0);
      expect(free.payment, (10000 / count).round());
    }
    expect(simulate({p: 100, n: 12}), isNull);
    for (final v in <Map<Input, num>>[
      {n: 1},
      {n: 121},
      {r: -1},
      {r: double.nan},
      {r: double.infinity},
      {p: 500, a: 10, n: 3},
      {p: 500, a: 300, n: 2, r: 0},
    ]) {
      expect(() => simulate(v), throwsArgumentError);
    }
  });
  late Directory dir;
  late Box<String> box;
  setUp(() async {
    await initializeDateFormatting();
    dir = await Directory.systemTemp.createTemp();
    Hive.init(dir.path);
    box = await Hive.openBox<String>('test');
  });
  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });
  test('Hive offline, cópia, atualização, ordem e exclusão', () async {
    final repo = FinancingSimulationRepository(box, 'BRL');
    final f = simulate({p: 1000000, n: 24, a: 55000})!;
    final inputs = {p: '10000,00', n: '24', a: '550,00'};
    final first = await repo.save(f, inputs, '', true);
    inputs[n] = '12';
    expect(first.inputs[n], '24');
    expect(first.name, isNull);
    final second = await repo.save(f, first.inputs, 'Banco', false);
    expect(repo.recent().first.name, 'Banco');
    await repo.save(f, first.inputs, 'Teste', true, previous: first);
    expect(repo.recent().first.id, first.id);
    expect(repo.recent(), hasLength(2));
    await repo.delete(second);
    await box.close();
    box = await Hive.openBox<String>('test');
    final loaded = FinancingSimulationRepository(box, 'BRL').recent().single;
    expect(loaded.annual, isTrue);
    expect(loaded.changed(f), isFalse);
    expect(loaded.inputs, first.inputs);
    expect(loaded.name, 'Teste');
  });
  for (final dark in [true, false]) {
    testWidgets('Lista, teclado, cálculos e limpeza ($dark)', (tester) async {
      tester.view.physicalSize = Size(dark ? 320 : 420, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      int mode = -1;
      final forms = List.generate(3, (_) => GlobalKey<CalculatorFormState>());
      final memory = await tester.runAsync(
        () => Hive.openBox<String>("widget", bytes: Uint8List(0)),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: dark ? appTheme() : ThemeData.light(),
          home: StatefulBuilder(
            builder: (context, update) => Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    if (mode >= 0)
                      CalculatorHistoryButton(
                        box: memory!,
                        currency: 'BRL',
                        mode: mode,
                        onPressed: () =>
                            forms[mode].currentState!.showHistory(),
                      ),
                    Calculators(
                      box: memory!,
                      currency: 'BRL',
                      mode: mode,
                      formKey: mode < 0 ? null : forms[mode],
                      onMode: (value) => update(() => mode = value),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.byType(CalculatorListItem), findsNWidgets(4));
      expect(find.byType(TextFormField), findsNothing);
      Future<void> tap(String text) async {
        final target = find.text(text);
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      Future<void> enter(int index, String text) async {
        final target = find.byType(TextFormField).at(index);
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.enterText(target, text);
        await tester.pumpAndSettle();
      }

      Future<void> openHistory() async {
        final button = find.byTooltip(Copy.recent);
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
      }

      await tap(S.modes[0]);
      await enter(0, '100');
      await enter(1, '10');
      await enter(2, '900');
      expect(find.text(Copy.good), findsOneWidget);
      await enter(2, '1100');
      expect(find.text(Copy.bad), findsOneWidget);
      tester.testTextInput.hide();
      await tester.pumpAndSettle();
      expect(find.byTooltip(Copy.recent), findsNothing);
      await tap(Copy.save);
      expect(find.byTooltip(Copy.recent), findsOneWidget);
      await tester.pump(Motion.message);
      await tester.pumpAndSettle();
      await tap(Copy.clear);
      expect(find.text(Copy.start), findsOneWidget);
      await openHistory();
      await tester.tap(find.byType(RowCard));
      await tester.pumpAndSettle();
      expect(find.byType(RowCard), findsNothing);
      expect(find.text(Copy.bad), findsOneWidget);
      expect(find.text(S.remove), findsOneWidget);
      await openHistory();
      expect(find.byTooltip(S.remove), findsNothing);
      await tester.tap(find.byType(RowCard));
      await tester.pumpAndSettle();
      await tap(S.remove);
      await tap(S.confirm);
      expect(find.text(S.remove), findsNothing);
      expect(find.text(Copy.start), findsOneWidget);
      expect(
        tester
            .widgetList<EditableText>(find.byType(EditableText))
            .map((field) => field.controller.text),
        everyElement(isIn(['', '0,00'])),
      );
      expect(find.byTooltip(Copy.recent), findsNothing);
      expect(memory!.length, 0);
      await tester.pump(Motion.undo);
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tap(S.modes[2]);
      await enter(0, '100000');
      await enter(1, '10');
      await enter(2, '11000');
      expect(find.text(Copy.cashWins), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tap(S.modes[1]);
      await enter(1, '1000000');
      await enter(2, '55000');
      await enter(3, '24');
      await tap(Copy.periods.last.toUpperCase());
      await tap(Copy.save);
      expect(memory.length, 1);
      expect(find.text(Copy.saved), findsOneWidget);
      await tester.pump(Motion.message);
      await tester.pumpAndSettle();
      await tap(Copy.clear);
      expect(find.text(Copy.pay), findsNothing);
      expect(find.byType(RowCard), findsNothing);
      await openHistory();
      await tester.tap(find.byType(RowCard));
      await tester.pumpAndSettle();
      expect(find.text(Copy.pay), findsOneWidget);
      await enter(0, 'Banco');
      await tap(Copy.another);
      expect(memory.length, 2);
    });
  }

  testWidgets('Recalcula automaticamente ao editar o campo derivado sem limpar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final memory = await tester.runAsync(
      () => Hive.openBox<String>('auto', bytes: Uint8List(0)),
    );
    int mode = 1;
    final formKey = GlobalKey<CalculatorFormState>();
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: StatefulBuilder(
          builder: (context, update) => Scaffold(
            body: SingleChildScrollView(
              child: Calculators(
                box: memory!,
                currency: 'BRL',
                mode: mode,
                formKey: formKey,
                onMode: (value) => update(() => mode = value),
              ),
            ),
          ),
        ),
      ),
    );
    Future<void> enter(int index, String text) async {
      final target = find.byType(TextFormField).at(index);
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.enterText(target, text);
      await tester.pumpAndSettle();
    }

    // Financiamento: 3 campos (financiado, parcela, parcelas) -> taxa automática.
    await enter(1, '1000000');
    await enter(2, '55000');
    await enter(3, '24');
    expect(find.text(Copy.invalidLoan), findsNothing);
    expect(formKey.currentState!.controllers[r]!.text, isNotEmpty);

    // Editar a taxa com os 3 preenchidos recalcula a parcela automaticamente.
    await enter(4, '2');
    expect(find.text(Copy.invalidLoan), findsNothing);
    expect(formKey.currentState!.controllers[a]!.text, '528,71');

    // Editar a parcela novamente recalcula a taxa automaticamente.
    await enter(2, '55000');
    expect(find.text(Copy.invalidLoan), findsNothing);
    expect(formKey.currentState!.loan!.payment, 55000);
    expect(formKey.currentState!.manual.containsKey(r), isFalse);

    // Promoções: editar total com unitário e quantidade preenchidos recalcula unitário.
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: Calculators(
              box: memory!,
              currency: 'BRL',
              mode: 0,
              formKey: formKey,
              onMode: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await enter(0, '100');
    await enter(1, '10');
    expect(find.text(Copy.fields[t]!), findsOneWidget);
    expect(formKey.currentState!.expected, 1000);
    await enter(2, '900');
    expect(find.byType(TextFormField), findsNWidgets(3));
    expect(find.text(Copy.good), findsOneWidget);

    // À vista ou parcelado: editar total parcelado recalcula o valor da parcela.
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: Calculators(
              box: memory,
              currency: 'BRL',
              mode: 2,
              formKey: formKey,
              onMode: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await enter(0, '100000');
    await enter(1, '10');
    await enter(2, '11000');
    expect(find.text(Copy.cashWins), findsOneWidget);
    await enter(3, '95000');
    expect(find.text(Copy.invalid), findsNothing);
    expect(formKey.currentState!.controllers[a]!.text, '95,00');
    expect(find.text(Copy.partsWin), findsOneWidget);
  });
}
