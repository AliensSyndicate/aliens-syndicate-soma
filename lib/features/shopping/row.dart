import 'package:flutter/material.dart';

import '../../design/ui.dart';
import 'receipt/receipt_model.dart';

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
      spacing: Gap.m,
      children: [
        IconCircle(
          Symbols.cart,
          size: Dim.avatar,
          iconSize: Dim.avatarIcon,
          color: InkTone.forest,
          background: context.surfaceAlt,
          borderColor: InkTone.transparent,
        ),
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
                      style: Type.body.copyWith(
                        fontWeight: Weight.semibold,
                        color: context.ink,
                      ),
                    ),
                  ),
                  if (amount case final value?)
                    Flexible(
                      child: digits(
                        value,
                        style: Type.body.copyWith(fontWeight: Weight.semibold),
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

/// Linha do carrinho sem produtos: um traço em cada coluna.
class CartEmptyLine extends StatelessWidget {
  const CartEmptyLine({super.key});
  Widget get dash => const AppText('—', style: Type.itemLabel, muted: true);
  @override
  Widget build(BuildContext context) => Padding(
    padding: Pad.listItem,
    child: CartColumns(
      unit: dash,
      total: dash,
      quantity: Center(child: dash),
    ),
  );
}

class CartItemLine extends StatelessWidget {
  final String name, quantity, unit, total;
  final VoidCallback decrease, increase;
  // Quantidade zerada, ainda à espera de sair da lista.
  final bool pending;
  // Campos lidos com pouca confiança, destacados para conferência.
  final Set<ReceiptField> doubts;
  final VoidCallback? onTap;
  const CartItemLine({
    super.key,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.total,
    required this.decrease,
    required this.increase,
    required this.pending,
    this.doubts = const {},
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => onTap == null
      ? _line(context)
      : InkWell(enableFeedback: false, onTap: onTap, child: _line(context));

  Color? _alert(BuildContext context, ReceiptField field) =>
      doubts.contains(field) ? context.warning : null;

  Widget _line(BuildContext context) => Padding(
    padding: Pad.listItem,
    child: CartColumns(
      name: Text(
        name,
        style: Type.itemLabel.copyWith(
          color: _alert(context, ReceiptField.name),
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      unit: digits(
        unit,
        style: Type.itemLabel,
        color: _alert(context, ReceiptField.price) ?? context.ink,
      ),
      total: digits(
        total,
        style: Type.itemLabel,
        color: _alert(context, ReceiptField.total) ?? context.forest,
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
                  : Type.itemLabel.copyWith(
                      color: _alert(context, ReceiptField.quantity),
                    ),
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
