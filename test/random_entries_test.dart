import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/features/finance/domain/dates.dart';
import 'package:soma/main.dart';

const _words = [
  'Mercado',
  'Padaria',
  'Academia',
  'Farmácia',
  'Cinema',
  'Oficina',
  'Livraria',
  'Pizzaria',
];
const _banks = ['Nubank', 'Itaú', 'Inter', 'Caixa', 'Bradesco', 'Sicredi'];
const _notes = [
  'Compra do mês',
  'Pagamento combinado',
  'Conferir depois',
  'Reembolso pendente',
];

void main() {
  late Store store;
  setUp(() async {
    store = Store(await Hive.openBox<String>('random', bytes: Uint8List(0)));
  });
  tearDown(() async {
    await Hive.close();
  });

  testWidgets('Cria uma despesa e uma receita aleatórias e salva', (t) async {
    final random = Random();
    String pick(List<String> items) => items[random.nextInt(items.length)];
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();

    Future<void> choose(String field, String option) async {
      await t.ensureVisible(find.text(field));
      await t.pumpAndSettle();
      await t.tap(find.text(field));
      await t.pumpAndSettle();
      final panel = find.byKey(const ValueKey('sheet'));
      final target = find.descendant(of: panel, matching: find.text(option));
      await t.scrollUntilVisible(
        target,
        120,
        // O campo de busca também tem rolagem própria; vale a da lista.
        scrollable: find.descendant(
          of: find.descendant(
            of: panel,
            matching: find.byType(SingleChildScrollView),
          ),
          matching: find.byType(Scrollable),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(target);
      await t.pumpAndSettle();
    }

    Future<void> type(String key, String text) async {
      await t.enterText(find.byKey(ValueKey(key)), text);
      await t.pumpAndSettle();
    }

    final expenseName = '${pick(_words)} ${random.nextInt(900) + 100}';
    final expenseTotal = 1000 + random.nextInt(90000);
    final expenseParts = 2 + random.nextInt(11);
    final expenseCategory = pick(
      expenseGroups.expand((g) => g.$2.map((c) => c.$1)).toList(),
    );
    final expenseMethod = pick(paymentMethods);
    final expenseBank = pick(_banks);
    final expenseNotes = pick(_notes);

    await t.tap(find.byTooltip(S.menu));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.tabs[2]));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.menu));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.newEntry));
    await t.pumpAndSettle();
    await type(S.name, expenseName);
    await type(
      S.amount,
      '${expenseTotal ~/ 100},${(expenseTotal % 100).toString().padLeft(2, '0')}',
    );
    await choose(
      S.frequencies[Frequency.monthly.index],
      S.frequencies[Frequency.installment.index],
    );
    await type(S.parts, '$expenseParts');
    await choose(S.none, expenseCategory);
    await choose(S.noMethod, expenseMethod);
    await type(S.bank, expenseBank);
    await type(S.notes, expenseNotes);
    await t.ensureVisible(find.text(S.save));
    await t.pumpAndSettle();
    await t.tap(find.text(S.save));
    await t.pumpAndSettle();

    final expense = store.book.series.singleWhere(
      (s) => s.base.name == expenseName,
    );
    expect(expense.base.income, false);
    expect(expense.base.category, expenseCategory);
    expect(expense.base.method, expenseMethod);
    expect(expense.base.bank, expenseBank);
    expect(expense.base.notes, expenseNotes);
    expect(expense.end, expenseParts);
    final paid = [
      for (var i = 0; i < expenseParts; i++) expense.at(i)!.bill.amount,
    ];
    expect(paid.reduce((a, b) => a + b), expenseTotal);

    final incomeName = '${pick(_words)} ${random.nextInt(900) + 100}';
    final incomeAmount = 1000 + random.nextInt(900000);
    final incomeCategory = pick(
      incomeGroups.expand((g) => g.$2.map((c) => c.$1)).toList(),
    );
    final incomeMethod = pick(paymentMethods);
    final incomeBank = pick(_banks);
    final incomeNotes = pick(_notes);

    await t.tap(find.byTooltip(S.menu));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.newEntry));
    await t.pumpAndSettle();
    await t.tap(find.text(S.income));
    await t.pumpAndSettle();
    await type(S.name, incomeName);
    await type(
      S.amount,
      '${incomeAmount ~/ 100},${(incomeAmount % 100).toString().padLeft(2, '0')}',
    );
    await choose(S.none, incomeCategory);
    await choose(S.noMethod, incomeMethod);
    await type(S.bank, incomeBank);
    await type(S.notes, incomeNotes);
    await t.ensureVisible(find.text(S.save));
    await t.pumpAndSettle();
    await t.tap(find.text(S.save));
    await t.pumpAndSettle();

    final income = store.book.series.singleWhere(
      (s) => s.base.name == incomeName,
    );
    expect(income.base.income, true);
    expect(income.base.amount, incomeAmount);
    expect(income.base.category, incomeCategory);
    expect(income.base.method, incomeMethod);
    expect(income.base.bank, incomeBank);
    expect(income.base.notes, incomeNotes);
    expect(income.frequency, Frequency.monthly);

    debugPrint(
      'DESPESA: $expenseName | total ${expenseTotal ~/ 100},${expenseTotal % 100} | '
      '$expenseParts parcelas | $expenseCategory | $expenseMethod | $expenseBank | $expenseNotes',
    );
    debugPrint(
      'RECEITA: $incomeName | ${incomeAmount ~/ 100},${incomeAmount % 100} | '
      '$incomeCategory | $incomeMethod | $incomeBank | $incomeNotes',
    );
  });
}
