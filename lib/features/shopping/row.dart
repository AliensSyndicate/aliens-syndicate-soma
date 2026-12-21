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

/// Colunas do extrato: o nome ocupa mais espaço; os números ficam alinhados à direita.
Widget cartColumns(List<Widget> cells) => Row(
  children: [
    for (final (i, cell) in cells.indexed)
      Expanded(
        flex: i == 0 ? 4 : 2,
        child: Align(
          alignment: i == 0 ? Alignment.centerLeft : Alignment.centerRight,
          child: cell,
        ),
      ),
  ],
);

/// Cabeçalho da tabela de itens, com a mesma divisão de colunas das linhas.
class CartTableHeader extends StatelessWidget {
  const CartTableHeader({super.key});
  @override
  Widget build(BuildContext context) => Column(
    spacing: Gap.xs,
    children: [
      cartColumns([
        AppText(S.colItem, style: Type.small, muted: true),
        AppText(S.colPrice, style: Type.small, muted: true),
        AppText(S.colUnit, style: Type.small, muted: true),
        AppText(S.colTotal, style: Type.small, muted: true),
      ]),
      const Divider(),
    ],
  );
}

/// Item do carrinho em uma linha, como no extrato.
class CartItemLine extends StatelessWidget {
  final String name, quantity, unit, total;
  final VoidCallback onTap;
  const CartItemLine({
    super.key,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.total,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => RowCard(
    first: false,
    last: false,
    plain: true,
    onTap: onTap,
    child: cartColumns([
      AppText(name),
      AppText(unit, style: Type.small, muted: true),
      AppText(quantity, style: Type.small, muted: true),
      digits(total, style: Type.body, color: context.ink),
    ]),
  );
}
