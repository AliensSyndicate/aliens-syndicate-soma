import 'package:flutter/material.dart';

import '../../design/ui.dart';

class CartRow extends StatelessWidget {
  final int index, count;
  final String name;
  final Widget detail;
  final String? amount;
  final VoidCallback onTap;
  final List<Widget> actions;
  const CartRow({
    super.key,
    required this.index,
    required this.count,
    required this.name,
    required this.detail,
    this.amount,
    required this.onTap,
    this.actions = const [],
  });
  @override
  Widget build(BuildContext context) => RowCard(
    first: index == 0,
    last: index == count - 1,
    onTap: onTap,
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Gap.xs,
            children: [
              Row(
                spacing: Gap.s,
                children: [
                  Expanded(
                    child: AppText(
                      name,
                      style: Type.lead.copyWith(
                        color: context.ink,
                        fontSize: TypeSize.lead + 2,
                      ),
                    ),
                  ),
                  if (amount case final value?)
                    Flexible(
                      child: digits(
                        value,
                        style: Type.body,
                        color: context.ink,
                      ),
                    ),
                ],
              ),
              detail,
            ],
          ),
        ),
        ...actions,
      ],
    ),
  );
}

/// Colunas compartilhadas pelo cabeçalho e pelos itens, para ficarem alinhados.
class CartColumns extends StatelessWidget {
  final Widget? name;
  final Widget unit, total, quantity;
  const CartColumns({
    super.key,
    this.name,
    required this.unit,
    required this.total,
    required this.quantity,
  });
  @override
  Widget build(BuildContext context) => Row(
    spacing: Gap.s,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ?name,
            Row(
              spacing: Gap.s,
              children: [
                Expanded(child: unit),
                Expanded(child: total),
              ],
            ),
          ],
        ),
      ),
      SizedBox(width: Dim.quantityColumn, child: quantity),
    ],
  );
}

class CartColumnTitles extends StatelessWidget {
  const CartColumnTitles({super.key});
  Widget title(String text) =>
      AppText(text, style: Type.itemLabel, muted: true);
  @override
  Widget build(BuildContext context) => CartColumns(
    unit: title(S.unitColumn),
    total: title(S.total),
    quantity: title(S.quantity),
  );
}

class CartItemLine extends StatelessWidget {
  final String name, quantity, unit, total;
  final VoidCallback decrease, increase;
  // Quantidade zerada, ainda à espera de sair da lista.
  final bool pending;
  const CartItemLine({
    super.key,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.total,
    required this.decrease,
    required this.increase,
    required this.pending,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: Pad.listItem,
    child: CartColumns(
      name: Text(
        name,
        style: Type.itemLabel,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      unit: digits(unit, style: Type.itemLabel, color: context.ink),
      total: digits(
        total,
        style: Type.itemLabel,
        color: Theme.of(context).colorScheme.primary,
      ),
      quantity: Row(
        children: [
          squareAction(
            S.reduceItem,
            Symbols.minus,
            pending ? null : decrease,
            tone: (context) => context.error,
          ),
          Expanded(
            child: AppText(
              quantity,
              textAlign: TextAlign.center,
              style: pending
                  ? Type.itemLabel.copyWith(color: context.error)
                  : Type.itemLabel,
            ),
          ),
          squareAction(
            S.increaseItem,
            Symbols.add,
            increase,
            tone: (context) => context.success,
          ),
        ],
      ),
    ),
  );
}
