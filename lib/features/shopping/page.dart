import 'package:flutter/material.dart';

import '../../design/ui.dart';
import '../finance/data/store.dart';
import '../finance/domain/dates.dart';
import '../finance/domain/money.dart';
import '../finance/presentation/validation.dart';
import 'cart.dart';

class Shopping extends StatefulWidget {
  final CartStore carts;
  final Store store;
  final String currency;
  const Shopping(this.carts, this.store, {super.key, required this.currency});
  @override
  State<Shopping> createState() => ShoppingState();
}

class ShoppingState extends State<Shopping> {
  String? selected;
  void selectCart(String id) => setState(() => selected = id);
  CartStore get carts => widget.carts;

  Cart? get current =>
      carts.find(selected) ?? (carts.carts.isEmpty ? null : carts.carts.first);

  Future<void> run(Future<void> Function() job) async {
    try {
      await job();
    } catch (_) {
      if (mounted) message(context, S.error);
    }
  }

  bool creating = false;
  Future<void> create() async {
    if (creating) return;
    creating = true;
    try {
      final cart = await editCartInfo(context, null, widget.currency);
      if (cart == null) return;
      await run(() async {
        await carts.save(cart);
        if (mounted) setState(() => selected = cart.id);
      });
    } finally {
      creating = false;
    }
  }

  Future<void> rename(Cart cart) async {
    final next = await editCartInfo(context, cart, widget.currency);
    if (next != null) await run(() => carts.save(next));
  }

  Future<void> remove(Cart cart) async {
    if (!await confirm(context, S.deleteCartQuestion)) return;
    await run(() async {
      await carts.remove(cart.id);
      if (mounted) setState(() => selected = null);
    });
  }

  Future<void> editItem(Cart cart, {int? index}) async {
    final line = await editCartLine(
      context,
      widget.currency,
      index == null ? null : cart.items[index],
    );
    if (line == null) return;
    if (index == null) {
      cart.items.add(line);
    } else {
      cart.items[index] = line;
    }
    await run(() => carts.save(cart));
  }

  Future<void> addExpenses(Cart cart) async {
    final now = DateTime.now();
    final open = widget.store.book
        .range(month(now), month(now, 1), currency: widget.currency)
        .where((o) => !o.bill.income && o.remaining > 0)
        .toList();
    final chosen = await sheet<List<CartLine>>(
      context,
      title: S.monthExpenses,
      child: _ExpensePicker(
        open.map((o) => (o.bill.name, o.remaining)).toList(),
        widget.currency,
      ),
    );
    if (chosen == null || chosen.isEmpty) return;
    cart.items.addAll(chosen);
    await run(() => carts.save(cart));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: carts,
    builder: (context, _) {
      final cart = current;
      return CollapsingPage(
        header: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Gap.m,
          children: [
            Row(
              children: [
                Expanded(child: Text(S.cart, style: Type.heading)),
                captionAction(onPressed: create, title: S.create),
              ],
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                spacing: Gap.s,
                children: [
                  for (final c in carts.carts)
                    Pill(
                      c.name,
                      selected: c.id == cart?.id,
                      onPressed: () => setState(() => selected = c.id),
                    ),
                ],
              ),
            ),
          ],
        ),
        child: cart == null
            ? Padding(
                padding: Pad.tile,
                child: Center(child: label(context, S.noCarts)),
              )
            : _CartView(cart, this),
      );
    },
  );
}

class _CartView extends StatelessWidget {
  final Cart cart;
  final ShoppingState page;
  const _CartView(this.cart, this.page);

  @override
  Widget build(BuildContext context) {
    final currency = page.widget.currency;
    final balance = cart.balance;
    final items = cart.items;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Gap.m,
      children: [
        panel(context, [
          heading(
            cart.name,
            action(S.editCart, Symbols.edit, () => page.rename(cart)),
          ),
          digits(
            money(balance, currency),
            style: Type.large,
            color: balance < 0 ? context.error : context.success,
          ),
          label(context, S.balance),
          pair(S.initialBudget, money(cart.budget, currency)),
          const Divider(),
          Row(
            spacing: Gap.s,
            children: [
              amountTile(
                context,
                S.monthExpenses,
                money(cart.expenses, currency),
                Symbols.expense,
              ),
              amountTile(
                context,
                S.purchases,
                money(cart.purchases, currency),
                Symbols.expense,
              ),
            ],
          ),
        ]),
        Row(
          spacing: Gap.s,
          children: [
            Expanded(child: primary(S.addItem, () => page.editItem(cart))),
            Expanded(
              child: outlineAction(
                onPressed: () => page.addExpenses(cart),
                title: S.addMonthExpenses,
              ),
            ),
          ],
        ),
        if (items.isEmpty)
          Padding(
            padding: Pad.tile,
            child: Center(child: label(context, S.emptyCart)),
          ),
        // Chave pelo índice: editar troca só o conteúdo, e remover encolhe o último.
        AnimatedItems(gap: 0, [
          for (final (i, line) in items.indexed)
            AnimatedItem(
              i,
              RowCard(
                first: i == 0,
                last: i == items.length - 1,
                onTap: () => page.editItem(cart, index: i),
                child: Row(
                  spacing: Gap.s,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: Gap.xs,
                        children: [
                          Text(
                            line.name,
                            style: Type.lead.copyWith(
                              fontSize: TypeSize.lead + 2,
                            ),
                          ),
                          label(
                            context,
                            '${line.quantity} × ${money(line.price, currency)}',
                          ),
                        ],
                      ),
                    ),
                    digits(
                      money(line.subtotal, currency),
                      style: Type.lead.copyWith(fontSize: TypeSize.lead - 2),
                    ),
                    action(S.remove, Symbols.remove, () {
                      cart.items.removeAt(i);
                      page.run(() => page.carts.save(cart));
                    }),
                  ],
                ),
              ),
            ),
        ]),
        textAction(
          onPressed: () => page.remove(cart),
          title: S.deleteCart,
          destructive: true,
        ),
      ],
    );
  }
}

class _ExpensePicker extends StatefulWidget {
  final List<(String, int)> options;
  final String currency;
  const _ExpensePicker(this.options, this.currency);
  @override
  State<_ExpensePicker> createState() => _ExpensePickerState();
}

class _ExpensePickerState extends State<_ExpensePicker> {
  late final marked = <int>{for (var i = 0; i < widget.options.length; i++) i};

  @override
  Widget build(BuildContext context) => stack([
    if (widget.options.isEmpty) label(context, S.noMonthExpenses),
    for (final (i, o) in widget.options.indexed)
      CheckboxListTile(
        contentPadding: Pad.none,
        value: marked.contains(i),
        onChanged: (v) => setState(() => v! ? marked.add(i) : marked.remove(i)),
        title: Text(o.$1),
        subtitle: Text(money(o.$2, widget.currency)),
      ),
    if (widget.options.isNotEmpty)
      primary(
        S.addMonthExpenses,
        marked.isEmpty
            ? null
            : () => Navigator.pop(context, [
                for (final i in marked.toList()..sort())
                  CartLine(
                    widget.options[i].$1,
                    1,
                    widget.options[i].$2,
                    expense: true,
                  ),
              ]),
      ),
  ]);
}

Future<Cart?> editCartInfo(BuildContext context, Cart? cart, String currency) =>
    sheet<Cart>(
      context,
      title: cart == null ? S.newCart : S.editCart,
      child: _CartForm(cart, currency),
    );

class _CartForm extends StatefulWidget {
  final Cart? cart;
  final String currency;
  const _CartForm(this.cart, this.currency);
  @override
  State<_CartForm> createState() => _CartFormState();
}

class _CartFormState extends State<_CartForm> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.cart?.name ?? '');
  late final budget = TextEditingController(
    text: widget.cart == null ? '' : decimal(widget.cart!.budget),
  );

  @override
  void dispose() {
    name.dispose();
    budget.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Form(
    key: form,
    child: stack([
      field(S.cartName, name, required: true, maxLength: 40),
      field(
        S.initialBudget,
        budget,
        currency: widget.currency,
        validate: (v) => InputRules.amount(v, allowZero: true),
      ),
      primary(S.save, () {
        if (!form.currentState!.validate()) return;
        final value = parseCents(budget.text) ?? 0;
        final title = name.text.trim();
        Navigator.pop(
          context,
          widget.cart?.renamed(title, value) ?? Cart(title, budget: value),
        );
      }),
    ]),
  );
}

Future<CartLine?> editCartLine(
  BuildContext context,
  String currency,
  CartLine? line,
) => sheet<CartLine>(
  context,
  title: line == null ? S.addItem : S.editItem,
  child: _LineForm(line, currency),
);

class _LineForm extends StatefulWidget {
  final CartLine? line;
  final String currency;
  const _LineForm(this.line, this.currency);
  @override
  State<_LineForm> createState() => _LineFormState();
}

class _LineFormState extends State<_LineForm> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.line?.name ?? '');
  late final quantity = TextEditingController(
    text: '${widget.line?.quantity ?? 1}',
  );
  late final price = TextEditingController(
    text: widget.line == null ? '' : decimal(widget.line!.price),
  );

  @override
  void dispose() {
    name.dispose();
    quantity.dispose();
    price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Form(
    key: form,
    child: stack([
      field(S.itemName, name, required: true, maxLength: 60),
      field(
        S.quantity,
        quantity,
        integer: true,
        required: true,
        validate: (v) => InputRules.integer(v, max: 99999),
      ),
      field(
        S.unitPrice,
        price,
        currency: widget.currency,
        required: true,
        validate: InputRules.amount,
      ),
      primary(S.save, () {
        if (!form.currentState!.validate()) return;
        Navigator.pop(
          context,
          CartLine(
            name.text.trim(),
            int.parse(quantity.text.trim()),
            parseCents(price.text)!,
            expense: widget.line?.expense ?? false,
          ),
        );
      }),
    ]),
  );
}
