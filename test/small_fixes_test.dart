import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/calculators/calculations.dart';
import 'package:soma/features/calculators/copy.dart';
import 'package:soma/features/calculators/fuel.dart';
import 'package:soma/features/finance/domain/dates.dart';
import 'package:soma/features/finance/domain/ledger.dart';
import 'package:soma/features/home/home.dart';

void main() {
  final due = DateTime(2026, 12, 10);

  Ledger installments() => Ledger()
    ..create(
      Bill('TV', 30000, due),
      frequency: Frequency.installment,
      parts: 3,
    );

  test('editar todas as parcelas preserva número, data e valor quitado', () {
    final book = installments();
    book.pay(book.series.single.at(0)!, 10000, due);
    final item = book.series.single.at(1)!;
    book.change(
      item,
      Scope.all,
      Bill('Televisão · 2/3', 12000, item.bill.due, category: 'Casa'),
    );
    final all = [for (var i = 0; i < 3; i++) book.series.single.at(i)!];
    expect(all.map((o) => o.bill.name), [
      'Televisão · 1/3',
      'Televisão · 2/3',
      'Televisão · 3/3',
    ]);
    expect(all.map((o) => o.bill.amount), [10000, 12000, 12000]);
    expect(all.map((o) => o.bill.category), everyElement('Casa'));
    expect(all.map((o) => o.bill.due), [
      for (var i = 0; i < 3; i++) addMonths(due, i),
    ]);
    expect(all.first.done, isTrue);
  });

  test('mudar a data de uma parcela desloca todas', () {
    final book = installments();
    final item = book.series.single.at(1)!;
    book.change(item, Scope.all, item.bill.dated(DateTime(2027, 1, 20)));
    expect(
      [for (var i = 0; i < 3; i++) book.series.single.at(i)!.bill.due],
      [DateTime(2026, 12, 20), DateTime(2027, 1, 20), DateTime(2027, 2, 20)],
    );
  });

  test('home lista atrasados e próximos sem valor', () {
    final book = Ledger()
      ..create(Bill('Antigo', 0, DateTime(2026, 12, 1)))
      ..create(Bill('Hoje', 0, due))
      ..create(Bill('Mensal', 0, due), frequency: Frequency.monthly);
    expect(closestBills(book, due, true).single.bill.name, 'Antigo');
    expect(closestBills(book, due, false), hasLength(3));
  });

  test('combustível calcula o campo que falta', () {
    expect(solveFuel(Fuel.total, price: 599, quantity: 40000), 23960);
    expect(solveFuel(Fuel.price, quantity: 40000, total: 23960), 599);
    expect(solveFuel(Fuel.quantity, price: 599, total: 10000), 16694);
    expect(solveFuel(Fuel.quantity, total: 10000), isNull);
  });

  testWidgets('tela de combustível preenche o terceiro campo', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: const Scaffold(
          body: SingleChildScrollView(child: FuelCalculator(currency: 'BRL')),
        ),
      ),
    );
    Finder input(String label) => find.byKey(ValueKey(label));
    await t.enterText(input(Copy.finalPrice), '10000');
    await t.enterText(input(S.quantity), '20');
    await t.pump();
    expect(find.text('5,00'), findsOneWidget);
    expect(find.text(Copy.auto), findsOneWidget);
  });
}
