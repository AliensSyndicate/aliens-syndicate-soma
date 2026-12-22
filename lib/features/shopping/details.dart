import 'package:flutter/material.dart';

import '../../design/ui.dart';
import '../finance/data/store.dart';
import '../finance/domain/dates.dart';
import '../finance/domain/ledger.dart';
import '../finance/domain/money.dart';
import '../finance/presentation/editor.dart';
import 'cart.dart';
import 'form.dart';
import 'row.dart';
import 'scanner.dart';

class CartDetails extends StatefulWidget {
  final CartStore carts;
  final Store store;
  final String id, currency;
  const CartDetails(
    this.carts,
    this.store,
    this.id,
    this.currency, {
    super.key,
  });
  @override
  State<CartDetails> createState() => _CartDetailsState();
}

class _CartDetailsState extends State<CartDetails> {
  Cart get cart => widget.carts.find(widget.id)!;
  bool sending = false, busy = false;
  // O UUID do carrinho é também a chave da série no livro sincronizado.
  bool get sent => widget.store.book.series.any((s) => s.id == widget.id);
  Future<void> send() async {
    if (sending || sent || cart.total <= 0) return;
    setState(() => sending = true);
    try {
      final bill = Bill(
        cart.name,
        cart.total,
        day(DateTime.now()),
        currency: widget.currency,
        description: cart.name,
      );
      await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => Editor(
            widget.store,
            bill,
            frequency: Frequency.once,
            sourceId: cart.id,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<bool> update(CartLine? line, [CartLine? previous]) async {
    if (busy) return false;
    setState(() => busy = true);
    try {
      final items = [...cart.items];
      if (previous == null) {
        items.add(line!);
      } else if (line == null) {
        items.remove(previous);
      } else {
        items[items.indexOf(previous)] = line;
      }
      await widget.carts.save(cart.withItems(items), product: line);
      return true;
    } catch (_) {
      if (mounted) message(context, S.error);
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> removeCart() async {
    if (!await confirm(context, S.deleteCartQuestion) || !mounted) return;
    setState(() => busy = true);
    try {
      await widget.carts.remove(widget.id);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => busy = false);
      message(context, S.error);
    }
  }

  Future<void> remove(CartLine line) async {
    if (await confirm(context, S.removeProduct) && mounted) {
      await update(null, line);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.carts, widget.store]),
    builder: (context, _) {
      if (widget.carts.find(widget.id) == null) return const SizedBox.shrink();
      final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
      final visibleHeight =
          MediaQuery.sizeOf(context).height -
          MediaQuery.viewInsetsOf(context).bottom -
          MediaQuery.paddingOf(context).vertical;
      final pinned =
          !keyboard &&
          visibleHeight >= Dim.cartSummaryHeight &&
          MediaQuery.textScalerOf(context).scale(TypeSize.body) <=
              TypeSize.lead;
      final summary = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CartSummary(cart, widget.currency),
          if (sent)
            const AppText(S.sentCart)
          else
            textAction(
              title: S.sendCart,
              onPressed: sending || busy || cart.total == 0 ? null : send,
            ),
        ],
      );
      return Theme(
        data: cartTheme(context),
        child: Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                if (!keyboard)
                  Semantics(
                    label: S.cart,
                    child: cartHeader(
                      context,
                      cart.name,
                      actions: [
                        action(
                          S.editCart,
                          Symbols.edit,
                          () => editCart(
                            context,
                            widget.carts,
                            widget.currency,
                            cart,
                          ),
                        ),
                        action(
                          S.deleteCart,
                          Symbols.remove,
                          busy || sending ? null : removeCart,
                        ),
                      ],
                    ),
                  ),
                if (pinned) Padding(padding: Pad.page, child: summary),
                Expanded(
                  child: cart.items.isEmpty
                      ? ResultsView(
                          header: pinned
                              ? null
                              : Padding(padding: Pad.page, child: summary),
                        )
                      : ListView.builder(
                          padding: Pad.page,
                          itemCount: cart.items.length + 1,
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (!pinned) summary,
                                  const CartTableHeader(),
                                ],
                              );
                            }
                            final line = cart.items[index - 1];
                            return CartItemLine(
                              name: line.name,
                              quantity:
                                  '${line.quantity} ${line.weight ? S.kg : S.un}',
                              unit: money(line.price, widget.currency),
                              total: money(line.subtotal, widget.currency),
                              onTap: () {
                                if (!busy) remove(line);
                              },
                            );
                          },
                        ),
                ),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight:
                        visibleHeight *
                        (keyboard
                            ? Dim.keyboardBarFraction
                            : Dim.cartBarFraction),
                  ),
                  child: Padding(
                    padding: Pad.page.copyWith(top: 0, bottom: 0),
                    child: FrostedBar(
                      floating: true,
                      child: SingleChildScrollView(
                        // Com o teclado, ancora na base para o botão de adicionar não sumir.
                        reverse: keyboard,
                        padding: Pad.page,
                        child: ProductBar(widget.carts, widget.currency, update),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class CartSummary extends StatelessWidget {
  final Cart cart;
  final String currency;
  const CartSummary(this.cart, this.currency, {super.key});
  @override
  Widget build(BuildContext context) {
    final balance = cart.balance;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (cart.budget != null)
          AppText('${S.initialBudget}: ${money(cart.budget!, currency)}'),
        const AppText(S.total, style: Type.small),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: AppText(money(cart.total, currency), style: Type.large),
        ),
        if (balance != null)
          AppText(
            '${balance < 0 ? S.excess : S.remainingBudget}: ${money(balance.abs(), currency)}',
            style: Type.lead.copyWith(
              color: balance < 0
                  ? context.error
                  : balance == 0
                  ? context.warning
                  : context.success,
            ),
          ),
      ],
    );
  }
}

class ProductBar extends StatefulWidget {
  final CartStore carts;
  final String currency;
  final Future<bool> Function(CartLine) submit;
  final CartLine? initial;
  const ProductBar(
    this.carts,
    this.currency,
    this.submit, {
    super.key,
    this.initial,
  });
  @override
  State<ProductBar> createState() => _ProductBarState();
}

class _ProductBarState extends State<ProductBar> {
  late final name = TextEditingController(text: widget.initial?.name);
  late final quantity = TextEditingController(
    text: widget.initial?.quantity ?? '1',
  );
  late final price = TextEditingController(
    text: widget.initial == null ? '' : decimal(widget.initial!.price),
  );
  ProductCode? code;
  late bool weight = widget.initial?.weight ?? false;
  int revision = 0;
  bool saving = false;
  @override
  void dispose() {
    name.dispose();
    quantity.dispose();
    price.dispose();
    super.dispose();
  }

  Future<void> scan() async {
    FocusScope.of(context).unfocus();
    final result = await Navigator.push<ProductCode>(
      context,
      MaterialPageRoute(builder: (_) => const ScannerPage()),
    );
    if (!mounted || result == null) return;
    final known = widget.carts.lookup(result.value);
    setState(() {
      code = result;
      name.text = known?.name ?? '';
      quantity.text = '1';
      weight = known?.weight ?? false;
      price.text = known == null ? '' : decimal(known.price);
      revision++;
    });
  }

  Future<void> save() async {
    if (saving) return;
    final units = parseQuantity(quantity.text);
    final amount = parseCents(price.text);
    if (name.text.trim().isEmpty || units == null || amount == null) {
      message(
        context,
        name.text.trim().isEmpty
            ? S.required
            : units == null
            ? S.invalidQuantity
            : S.invalidMoney,
      );
      return;
    }
    final old = widget.initial;
    final line = CartLine(
      name.text.trim(),
      1,
      amount,
      milli: units,
      id: old?.id,
      created: old?.created,
      barcode: code?.value ?? old?.barcode,
      format: code?.format ?? old?.format,
      expense: old?.expense ?? false,
      weight: weight,
    );
    setState(() => saving = true);
    final ok = await widget.submit(line);
    if (!mounted) return;
    setState(() {
      saving = false;
      if (ok && old == null) {
        code = null;
        name.clear();
        price.clear();
        quantity.text = '1';
        weight = false;
        revision++;
      }
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: Gap.s,
    children: [
      if (code != null)
        AppText(
          widget.carts.lookup(code!.value) == null
              ? S.unknownCode
              : S.priceHint,
          style: Type.small,
        ),
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(child: field(S.itemName, name)),
          if (widget.initial == null)
            action(S.scan, Symbols.scan, saving ? null : scan),
        ],
      ),
      Row(
        spacing: Gap.xs,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // O preço leva mais largura para o valor com a moeda não quebrar.
          Expanded(flex: 3, child: field(S.quantity, quantity, number: true)),
          // Mostra a unidade atual; o toque alterna entre unidade e quilo.
          letterAction(
            S.unitToggle,
            weight ? S.kg : S.un,
            saving ? null : () => setState(() => weight = !weight),
          ),
          Expanded(
            flex: 4,
            child: KeyedSubtree(
              key: ValueKey(revision),
              child: field(
                weight ? S.pricePerKg : S.unitPrice,
                price,
                currency: widget.currency,
              ),
            ),
          ),
          action(
            widget.initial == null ? S.addItem : S.save,
            widget.initial == null ? Symbols.add : Symbols.check,
            saving ? null : save,
          ),
        ],
      ),
    ],
  );
}
