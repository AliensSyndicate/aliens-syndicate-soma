import 'package:flutter/material.dart';

import '../../design/ui.dart';
import '../finance/domain/ledger.dart';
import '../finance/domain/money.dart';

class Balance extends StatelessWidget {
  final Report report;
  final String currency;
  final List<Json> cards;
  const Balance(
    this.report,
    this.currency, {
    super.key,
    this.cards = const [],
  });

  @override
  Widget build(BuildContext context) {
    final income = report.expectedIncome;
    final expense = report.expectedExpense;
    final total = income - expense;
    return Padding(
      padding: Pad.page.copyWith(top: Gap.m, bottom: Gap.xs),
      child: WalletBalanceCard(
        title: S.balanceShort,
        date: dayTitle(DateTime.now()),
        amount: money(total.abs(), currency),
        negative: total < 0,
        expensesLabel: S.expenses,
        expensesValue: money(expense, currency),
        incomesLabel: S.incomes,
        incomesValue: money(income, currency),
        cards: [
          for (final card in cards.take(3))
            (
              name: (card['name'] as String? ?? '').trim(),
              brand: (card['brand'] as String? ?? '').trim(),
            ),
        ],
      ),
    );
  }
}
