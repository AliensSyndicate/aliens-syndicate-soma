import 'package:flutter/material.dart';

import '../foundation.dart';
import '../molecules/content.dart';
import '../../features/finance/domain/ledger.dart';
import '../../features/finance/domain/money.dart';

/// Valor com ícone e legenda, lado a lado dentro de um painel de resumo.
Widget amountTile(
  BuildContext context,
  String title,
  String value,
  Glyph icon,
) => Expanded(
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
      digits(value),
    ],
  ),
);

class Summary extends StatelessWidget {
  final Report report;
  final String currency;
  const Summary(this.report, this.currency, {super.key});
  @override
  Widget build(BuildContext context) => panel(context, [
    label(context, S.realized),
    digits(money(report.realized, currency), style: Type.large),
    pair(S.projected, money(report.projected, currency)),
    const SizedBox(height: Gap.xs),
    Row(
      spacing: Gap.s,
      children: [
        amountTile(
          context,
          S.received,
          money(report.received, currency),
          Symbols.income,
        ),
        amountTile(
          context,
          S.paid,
          money(report.paid, currency),
          Symbols.expense,
        ),
      ],
    ),
  ]);
}
