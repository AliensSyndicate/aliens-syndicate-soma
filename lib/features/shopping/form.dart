import 'package:flutter/material.dart';

import '../../design/ui.dart';
import '../finance/domain/money.dart';
import 'cart.dart';
import 'receipt/receipt_capture.dart';
import 'receipt/receipt_model.dart';

Future<Cart?> editCart(
  BuildContext context,
  CartStore carts,
  String currency, {
  Cart? cart,
  ValueChanged<ReceiptScan>? onReceipt,
}) => Navigator.of(context).push<Cart>(
  MaterialPageRoute(
    builder: (_) => CartForm(carts, currency, cart, onReceipt: onReceipt),
  ),
);

class CartForm extends StatefulWidget {
  final CartStore carts;
  final String currency;
  final Cart? cart;
  final ValueChanged<ReceiptScan>? onReceipt;
  const CartForm(
    this.carts,
    this.currency,
    this.cart, {
    super.key,
    this.onReceipt,
  });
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

  // O contexto vem de dentro do tema do carrinho, que o sheet herda.
  Future<void> addReceipt(BuildContext context) async {
    final scan = await captureReceipt(context);
    if (scan != null && mounted) await save(scan);
  }

  Future<void> save([ReceiptScan? scan]) async {
    if (saving) return;
    final value = parseCents(budget.text);
    var title = name.text.trim();
    if (title.isEmpty && scan != null) title = S.cartReceiptName;
    final cart =
        widget.cart?.renamed(title, value) ??
        Cart(title, budget: value, userId: widget.carts.userId);
    setState(() => saving = true);
    try {
      await widget.carts.save(cart);
      if (scan != null) widget.onReceipt?.call(scan);
      if (mounted) Navigator.pop(context, cart);
    } catch (_) {
      if (mounted) {
        setState(() => saving = false);
        message(context, S.error, status: MessageStatus.error);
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
        footer: SaveButton(onPressed: valid && !saving ? () => save() : null),
        child: stack([
          field(S.cartName, name, required: true, onChanged: refresh),
          field(
            S.initialBudget,
            budget,
            currency: widget.currency,
            onChanged: refresh,
          ),
          if (widget.onReceipt != null)
            Builder(
              builder: (context) => boxAction(
                title: S.addReceipt,
                color: context.forest,
                onPressed: saving ? null : () => addReceipt(context),
              ),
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
      closeAction(onPressed: () => Navigator.maybePop(context)),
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
