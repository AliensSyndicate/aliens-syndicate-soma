import 'package:flutter/material.dart';

import '../../design/ui.dart';
import '../finance/domain/money.dart';
import 'cart.dart';

Future<Cart?> editCart(
  BuildContext context,
  CartStore carts,
  String currency, [
  Cart? cart,
]) => Navigator.of(context).push<Cart>(
  MaterialPageRoute(builder: (_) => CartForm(carts, currency, cart)),
);

class CartForm extends StatefulWidget {
  final CartStore carts;
  final String currency;
  final Cart? cart;
  const CartForm(this.carts, this.currency, this.cart, {super.key});
  @override
  State<CartForm> createState() => _CartFormState();
}

class _CartFormState extends State<CartForm> {
  late final name = TextEditingController(text: widget.cart?.name);
  late final budget = TextEditingController(
    text: widget.cart?.budget == null ? '' : decimal(widget.cart!.budget!),
  );
  bool saving = false;
  @override
  void dispose() {
    name.dispose();
    budget.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving) return;
    final value = parseCents(budget.text);
    final title = name.text.trim();
    final cart =
        widget.cart?.renamed(title, value) ??
        Cart(title, budget: value, userId: widget.carts.userId);
    setState(() => saving = true);
    try {
      await widget.carts.save(cart);
      if (mounted) Navigator.pop(context, cart);
    } catch (_) {
      if (mounted) {
        setState(() => saving = false);
        message(context, S.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    void refresh(String _) => setState(() {});
    final changed =
        widget.cart == null ||
        widget.cart!.name != name.text.trim() ||
        widget.cart!.budget != parseCents(budget.text);
    final valid =
        changed &&
        name.text.trim().isNotEmpty &&
        (budget.text.isEmpty || parseCents(budget.text) != null);
    return Theme(
      data: cartTheme(context),
      child: PageFrame(
        header: cartHeader(
          context,
          widget.cart == null ? S.newCart : S.editCart,
        ),
        footer: SaveButton(onPressed: valid && !saving ? save : null),
        child: stack([
          field(S.cartName, name, required: true, onChanged: refresh),
          field(
            S.initialBudget,
            budget,
            currency: widget.currency,
            onChanged: refresh,
          ),
        ]),
      ),
    );
  }
}

Widget cartHeader(
  BuildContext context,
  String title, {
  List<Widget> actions = const [],
}) => Padding(
  padding: Pad.sheetHeader,
  child: Row(
    children: [
      closeAction(
        onPressed: () => Navigator.maybePop(context),
        color: Theme.of(context).colorScheme.onSurface,
      ),
      Expanded(
        child: Text(
          title,
          style: Type.heading,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      toned(Theme.of(context).colorScheme.onSurface, actions),
    ],
  ),
);
