import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/domain/dates.dart';
import 'package:soma/features/finance/domain/ledger.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  test('reopen desfaz a conclusão do lançamento', () {
    final book = Ledger();
    final today = day(DateTime.now());
    book.create(Bill('Aluguel', 1000, today));
    final item = book.series.single.at(0)!;
    book.pay(item, item.remaining, today);
    expect(book.series.single.at(0)!.remaining, 0);
    book.reopen(book.series.single.at(0)!);
    expect(book.series.single.at(0)!.remaining, 1000);
  });

  testWidgets('item adiantado fica na lista e mostra selo Concluído', (
    t,
  ) async {
    final due = day(DateTime.now()).add(const Duration(days: 5));
    final s = Series(Bill('Seguro', 1000, due));
    Future<void> pump(Occurrence o, Future<void> Function(Occurrence) fn) =>
        t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Entries(
                'Teste',
                [o],
                (_) {},
                doneSeal: S.done,
                onComplete: fn,
              ),
            ),
          ),
        );
    Occurrence? done;
    await pump(s.at(0)!, (o) async {
      done = o;
      s.history[0] = [Payment(1000, day(DateTime.now()))];
    });
    await t.tap(find.byTooltip(S.conclude));
    await t.pump(const Duration(milliseconds: 500));
    await t.pump();
    expect(done, isNotNull);
    await pump(s.at(0)!, (_) async {});
    expect(find.text(S.done), findsOneWidget);
    expect(find.text(S.paidEarly), findsOneWidget);
  });
}
