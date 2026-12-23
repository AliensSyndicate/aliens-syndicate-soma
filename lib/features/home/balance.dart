import 'package:flutter/material.dart';

import '../../design/ui.dart';
import '../finance/domain/ledger.dart';
import '../finance/domain/money.dart';

class Balance extends StatelessWidget {
  final Report report;
  final String currency;
  const Balance(this.report, this.currency, {super.key});

  @override
  Widget build(BuildContext context) {
    // Conta o mês inteiro, inclusive o que ainda não foi pago ou recebido.
    final income = report.expectedIncome;
    final expense = report.expectedExpense;
    final total = income - expense;
    Widget seal(String title, int value, Color color) {
      final text = money(value, currency);
      return Semantics(
        label: '$title: $text',
        excludeSemantics: true,
        child: Seal(text, color),
      );
    }

    return Container(
      width: double.infinity,
      padding: Pad.page.copyWith(top: Gap.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Gap.s,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              label(context, S.balanceShort),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: digits(
                  money(total.abs(), currency),
                  style: Type.hero.copyWith(
                    color: switch (total.sign) {
                      1 => InkTone.green,
                      -1 => InkTone.red,
                      _ => context.ink,
                    },
                  ),
                ),
              ),
            ],
          ),
          Wrap(
            spacing: Gap.s,
            runSpacing: Gap.s,
            children: [
              seal(S.expenses, expense, InkTone.red),
              seal(S.incomes, income, InkTone.green),
            ],
          ),
          label(context, dayTitle(DateTime.now())),
        ],
      ),
    );
  }
}
