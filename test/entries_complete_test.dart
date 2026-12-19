import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/domain/dates.dart';
import 'package:soma/features/finance/domain/ledger.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  testWidgets('bolinha conclui lançamento atrasado', (t) async {
    final s = Series(
      Bill(
        'Aluguel',
        1000,
        day(DateTime.now()).subtract(const Duration(days: 3)),
      ),
    );
    Occurrence? done;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Entries(
            'Teste',
            [s.at(0)!],
            (_) {},
            onComplete: (o) async => done = o,
          ),
        ),
      ),
    );
    await t.tap(find.byTooltip(S.conclude));
    await t.pump();
    expect(done, isNull);
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 300));
    await t.pump();
    expect(done, isNotNull);
  });
}
