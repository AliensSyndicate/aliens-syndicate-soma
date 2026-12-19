import 'package:flutter/material.dart';

import '../foundation.dart';
import '../molecules/content.dart';
import '../../features/finance/domain/ledger.dart';
import '../../features/finance/domain/money.dart';

class Summary extends StatelessWidget {
  final Report report;
  final String currency;
  const Summary(this.report, this.currency, {super.key});
  @override
  Widget build(BuildContext context) {
    Widget amount(String title, int value, Glyph icon) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Gap.xs,
        children: [
          Row(
            spacing: Gap.xs,
            children: [
              Mark(icon, color: context.secondary, size: TypeSize.lead),
              Flexible(child: label(context, title)),
            ],
          ),
          digits(money(value, currency)),
        ],
      ),
    );
    return panel(context, [
      label(context, S.realized),
      digits(money(report.realized, currency), style: Type.large),
      pair(S.projected, money(report.projected, currency)),
      const Divider(),
      Row(
        spacing: Gap.s,
        children: [
          amount(S.received, report.received, Symbols.income),
          amount(S.paid, report.paid, Symbols.expense),
        ],
      ),
    ]);
  }
}
