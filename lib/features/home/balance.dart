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

    final tone = switch (total.sign) {
      1 => context.success,
      -1 => context.error,
      _ => context.ink,
    };

    return Padding(
      padding: Pad.page.copyWith(top: Gap.m, bottom: Gap.xs),
      child: Material(
        color: context.surface,
        borderRadius: Corners.panel,
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(color: context.accent),
              child: Padding(
                padding: Pad.input,
                child: Wrap(
                  spacing: Gap.s,
                  runSpacing: Gap.xs,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      S.balanceShort,
                      style: Type.lead.copyWith(color: context.onAccent),
                    ),
                    Text(
                      dayTitle(DateTime.now()),
                      style: Type.small.copyWith(
                        color: context.onAccent,
                        fontWeight: Weight.medium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: Pad.panel,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Gap.m,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: digits(
                      money(total.abs(), currency),
                      style: Type.hero.copyWith(color: tone),
                    ),
                  ),
                  Wrap(
                    spacing: Gap.s,
                    runSpacing: Gap.s,
                    children: [
                      seal(S.expenses, expense, context.error),
                      seal(S.incomes, income, context.success),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
