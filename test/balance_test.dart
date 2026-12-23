import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/domain/ledger.dart';
import 'package:soma/features/finance/domain/money.dart';
import 'package:soma/features/home/balance.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));
  testWidgets('Saldo do mês muda de cor', (t) async {
    Future<void> show(List<Series> series) => t.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: Scaffold(
          body: Balance(
            Report(Ledger()..series.addAll(series), DateTime.now(), 'BRL'),
            'BRL',
          ),
        ),
      ),
    );
    Series entry(int cents, {bool income = false}) =>
        Series(Bill('Item', cents, DateTime.now(), income: income));
    Color? color(String text) => t.widget<Text>(find.text(text)).style?.color;

    await show([entry(500), entry(200, income: true)]);
    expect(color(money(300)), InkTone.red);

    await show([entry(200), entry(500, income: true)]);
    expect(color(money(300)), InkTone.green);
  });
}
