import 'package:flutter/material.dart';

import '../../design/ui.dart';
import '../shopping/cart.dart';
import '../shopping/form.dart';
import 'copy.dart';

typedef CartOffer = ({int quantity, int price, int total});

/// Abre a escolha do carrinho e inclui nele o item calculado.
Future<void> addToCart(
  BuildContext context,
  CartStore carts,
  String currency,
  CartOffer offer,
  String suggestedName,
) async {
  FocusScope.of(context).unfocus();
  var name = suggestedName;
  // Vazio pede um carrinho novo, pelo Criar do cabeçalho.
  final picked = await sheet<String>(
    context,
    title: Copy.addToCart,
    action: Builder(
      builder: (c) =>
          captionAction(title: S.create, onPressed: () => Navigator.pop(c, '')),
    ),
    child: _CartChoice(carts, suggestedName, (typed) => name = typed),
  );
  if (picked == null || !context.mounted) return;
  final cart = picked.isEmpty
      ? await editCart(context, carts, currency)
      : carts.find(picked);
  if (cart == null || !context.mounted) return;
  try {
    final line = CartLine(
      name.trim().isEmpty ? suggestedName : name.trim(),
      offer.quantity,
      offer.price,
      total: offer.total,
    );
    await carts.save(cart.withItems([...cart.items, line]));
    if (context.mounted) {
      message(context, Copy.addedTo(cart.name), status: MessageStatus.success);
    }
  } catch (_) {
    if (context.mounted) {
      message(context, Copy.addFailed, status: MessageStatus.error);
    }
  }
}

class _CartChoice extends StatefulWidget {
  final CartStore carts;
  final String suggestedName;
  final ValueChanged<String> onName;
  const _CartChoice(this.carts, this.suggestedName, this.onName);
  @override
  State<_CartChoice> createState() => _CartChoiceState();
}

class _CartChoiceState extends State<_CartChoice> {
  late final name = TextEditingController(text: widget.suggestedName);

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => stack([
    field(S.itemName, name, onChanged: widget.onName),
    if (widget.carts.carts.isEmpty)
      const EmptyState(message: Copy.noCarts)
    else ...[
      heading(S.tabs[3]),
      Wrap(
        spacing: Gap.s,
        runSpacing: Gap.s,
        children: [
          for (final cart in widget.carts.carts.reversed)
            Pill(
              cart.name,
              selected: false,
              onPressed: () => Navigator.pop(context, cart.id),
            ),
        ],
      ),
    ],
  ]);
}
