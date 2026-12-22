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
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        spacing: Gap.s,
        children: [
          Expanded(child: AppText(name, style: Type.lead)),
          digits(total, style: Type.lead),
        ],
      ),
      Row(
        children: [
          Expanded(child: AppText(unit, style: Type.small, muted: true)),
          action(S.reduceItem, Symbols.minus, pending ? null : decrease),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: Dim.tap),
            child: AppText(
              quantity,
              textAlign: TextAlign.center,
              style: pending
                  ? Type.body.copyWith(color: context.error)
                  : Type.body,
            ),
          ),
          action(S.increaseItem, Symbols.add, increase),
        ],
      ),
      const Divider(),
    ],
  );
}
