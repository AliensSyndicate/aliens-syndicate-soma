import 'package:flutter/material.dart';

import '../../design/ui.dart';
import '../finance/domain/money.dart';
import 'cart.dart';

class Shopping extends StatefulWidget {
  final Cart cart;
  final Future<bool> Function(int) save;
  const Shopping(this.cart, this.save, {super.key});
  @override
  State<Shopping> createState() => _ShoppingState();
}

class _ShoppingState extends State<Shopping> {
  Cart get cart => widget.cart;
  Future<void> edit({int? index, bool budget = false}) async {
    final changed = await editCart(context, cart, index: index, budget: budget);
    if (changed && mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final left = cart.remaining;
    return Column(
      spacing: Gap.m,
      children: [
        panel(context, [
          heading(
            S.total,
            action(
              cart.budget == null ? S.noBudget : S.budget,
              Symbols.edit,
              () => edit(budget: true),
            ),
          ),
          digits(money(cart.total), style: Type.large),
          if (left != null) ...[
            pair(S.available, money(cart.budget!)),
            pair(
              left < 0
                  ? S.excess
                  : left == 0
                  ? S.reached
                  : S.remaining,
              money(left.abs()),
              color: left < 0
                  ? context.error
                  : left == 0
                  ? context.warning
                  : context.success,
            ),
          ] else
            textAction(onPressed: () => edit(budget: true), title: S.noBudget),
        ]),
        Expanded(
          child: ListView(
            children: [
              if (cart.items.isEmpty)
                Center(child: label(context, S.emptyCart)),
              for (final e in cart.items.indexed)
                itemTile(
                  onTap: () => edit(index: e.$1),
                  flush: true,
                  title: AppText('${e.$2.quantity} × ${money(e.$2.price)}'),
                  subtitle: digits(money(e.$2.subtotal)),
                  trailing: action(
                    S.remove,
                    Symbols.remove,
                    () => setState(() => cart.items.removeAt(e.$1)),
                  ),
                ),
            ],
          ),
        ),
        if (cart.items.isNotEmpty)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              textAction(
                onPressed: () async {
                  if (await confirm(context, S.clearQuestion) && mounted) {
                    setState(cart.clear);
                  }
                },
                title: S.clear,
              ),
              primary(S.finish, () async {
                if (await widget.save(cart.total) && mounted) {
                  setState(cart.clear);
                }
              }),
            ],
          ),
      ],
    );
  }
}

Future<bool> editCart(
  BuildContext context,
  Cart cart, {
  int? index,
  bool budget = false,
}) async {
  final line = index == null ? null : cart.items[index];
  final price = budget ? cart.budget : line?.price;
  final amount = TextEditingController(
    text: price == null ? '' : decimal(price),
  );
  final quantity = TextEditingController(text: '${line?.quantity ?? 1}');
  String? error;
  return await sheet<bool>(
        context,
        StatefulBuilder(
          builder: (c, update) => stack(
            budget
                ? S.budget
                : index == null
                ? S.addItem
                : S.editItem,
            [
              if (!budget) field(S.quantity, quantity, integer: true),
              field(budget ? S.available : S.unitPrice, amount, number: true),
              if (error != null) ErrorLabel(error!),
              primary(S.save, () {
                final value = parseCents(amount.text);
                final n = int.tryParse(quantity.text) ?? 0;
                if (budget && amount.text.isEmpty) {
                  cart.budget = null;
                } else if (value == null || value <= 0 || n < 1 || n > 99999) {
                  update(() => error = S.invalid);
                  return;
                } else if (budget) {
                  cart.budget = value;
                } else if (index == null) {
                  cart.items.add(CartLine(n, value));
                } else {
                  cart.items[index] = CartLine(n, value);
                }
                Navigator.pop(c, true);
              }),
            ],
          ),
        ),
      ) ??
      false;
}
