import 'dart:async';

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
  // Guardados à parte porque a remoção pendente ainda é gravada no dispose.
  late final carts = widget.carts;
  late final id = widget.id;
  Cart get cart => carts.find(id)!;
  bool sending = false, busy = false;
  // O UUID do carrinho é também a chave da série no livro sincronizado.
  bool get sent => widget.store.book.series.any((s) => s.id == id);

  final pending = <String>{};
  Timer? removal;
  Future<void> queue = Future.value();

  @override
  void dispose() {
    removeZeroed();
    super.dispose();
  }

  // Grava em fila para toques seguidos não partirem do mesmo estado antigo.
  Future<bool> apply(Cart Function(Cart) change, {CartLine? product}) {
    final result = queue.then((_) async {
      final current = carts.find(id);
      if (current == null) return false;
      try {
        await carts.save(change(current), product: product);
        return true;
      } catch (_) {
        if (mounted) message(context, S.error);
        return false;
      }
    });
    queue = result;
    return result;
  }

  // Ler de novo o mesmo produto soma na linha que já existe.
  Future<bool> add(CartLine line) => apply((cart) {
    final same = cart.items
        .where(
          (item) =>
              line.barcode != null &&
              !line.weight &&
              !item.weight &&
              !pending.contains(item.id) &&
              item.barcode == line.barcode &&
              item.name == line.name &&
              item.price == line.price &&
              item.units + line.units < 100000000,
        )
        .firstOrNull;
    return cart.withItems(
      same == null
          ? [...cart.items, line]
          : [
              for (final item in cart.items)
                item.id == same.id
                    ? item.withUnits(item.units + line.units)
                    : item,
            ],
    );
  }, product: line);

  void removeZeroed() {
    removal?.cancel();
    if (pending.isEmpty) return;
    final ids = {...pending};
    apply(
      (cart) => cart.withItems([
        for (final item in cart.items)
          if (!ids.contains(item.id)) item,
      ]),
    ).then((saved) {
      if (saved) pending.removeAll(ids);
    });
  }

  // A espera recomeça a cada toque em qualquer item.
  void postponeRemoval() {
    removal?.cancel();
    if (pending.isNotEmpty) removal = Timer(Motion.cartRemoval, removeZeroed);
  }

  void step(String lineId, int delta) {
    apply(
      (cart) => cart.withItems([
        for (final item in cart.items)
          item.id == lineId && item.units + delta > 0
              ? item.withUnits(item.units + delta)
              : item,
      ]),
    );
    postponeRemoval();
  }

  void decrease(CartLine line) {
    if (line.units > 1000) return step(line.id, -1000);
    setState(() => pending.add(line.id));
    postponeRemoval();
  }

  void increase(CartLine line) {
    if (pending.contains(line.id)) {
      setState(() => pending.remove(line.id));
      postponeRemoval();
    } else if (line.units + 1000 < 100000000) {
      step(line.id, 1000);
    }
  }

  Future<void> send() async {
    if (sending || sent) return;
    setState(() => sending = true);
    try {
      removeZeroed();
      await queue;
      if (!mounted || cart.total <= 0) return;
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

  Future<void> removeCart() async {
    if (!await confirm(context, S.deleteCartQuestion) || !mounted) return;
    removal?.cancel();
    pending.clear();
    setState(() => busy = true);
    try {
      await carts.remove(id);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => busy = false);
      message(context, S.error);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.carts, widget.store]),
    builder: (context, _) {
      if (widget.carts.find(widget.id) == null) return const SizedBox.shrink();
      final visibleHeight =
          MediaQuery.sizeOf(context).height -
          MediaQuery.paddingOf(context).vertical;
      final pinned =
          visibleHeight >= Dim.cartSummaryHeight &&
          MediaQuery.textScalerOf(context).scale(TypeSize.body) <=
              TypeSize.lead;
      final counted = cart.withItems([
        for (final item in cart.items)
          if (!pending.contains(item.id)) item,
      ]);
      final summary = Align(
        alignment: Alignment.centerLeft,
        child: CartSummary(counted, widget.currency),
      );
      return Theme(
        data: cartTheme(context),
        child: Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                Semantics(
                  label: S.cart,
                  child: cartHeader(
                    context,
                    cart.name,
                    actions: [
                      if (sent)
                        action(S.sentCart, Symbols.check, null)
                      else
                        action(
                          S.sendCart,
                          Symbols.receipt,
                          sending || busy || counted.total == 0 ? null : send,
                        ),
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
                              return pinned ? const SizedBox.shrink() : summary;
                            }
                            final line = cart.items[index - 1];
                            final zeroed = pending.contains(line.id);
                            return CartItemLine(
                              key: ValueKey(line.id),
                              name: line.name,
                              quantity:
                                  '${zeroed ? 0 : line.quantity} ${line.weight ? S.kg : S.un}',
                              unit: money(line.price, widget.currency),
                              total: money(
                                zeroed ? 0 : line.subtotal,
                                widget.currency,
                              ),
                              pending: zeroed,
                              decrease: () => decrease(line),
                              increase: () => increase(line),
                            );
                          },
                        ),
                ),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: visibleHeight * Dim.cartBarFraction,
                  ),
                  child: Padding(
                    padding: Pad.page.copyWith(top: 0, bottom: 0),
                    child: FrostedBar(
                      floating: true,
                      child: ProductBar(
                        carts,
                        widget.currency,
                        add,
                        itemCount: cart.items.length,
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
  final int itemCount;
  const ProductBar(
    this.carts,
    this.currency,
    this.submit, {
    super.key,
    required this.itemCount,
  });
  @override
  State<ProductBar> createState() => _ProductBarState();
}

enum _Mode { manual, scan }

class _ProductBarState extends State<ProductBar> {
  final name = TextEditingController();
  String quantity = '1', price = '';
  // Campo que recebe o teclado; o primeiro dígito substitui o que já estava nele.
  bool onPrice = true, replace = true;
  bool onName = false;
  _Mode? mode = _Mode.manual;
  ProductCode? code;
  bool weight = false, fromScan = false, saving = false;
  // Último código lido: enquanto continua à vista, não é contado de novo.
  String? recent, added;
  // Leitura que abriu o manual, guardada mesmo depois de vencer a espera.
  String? source;
  Timer? cooldown;

  @override
  void dispose() {
    cooldown?.cancel();
    name.dispose();
    super.dispose();
  }

  void select(_Mode value) {
    FocusScope.of(context).unfocus();
    setState(() {
      onName = false;
      added = null;
      mode = mode == value ? null : value;
      fromScan = false;
    });
  }

  void focus(bool priceField) {
    FocusScope.of(context).unfocus();
    setState(() {
      onName = false;
      onPrice = priceField;
      replace = true;
    });
  }

  void type(String key) {
    setState(() {
      var value = onPrice ? price : quantity;
      if (replace && key != NumericKeypad.erase) value = '';
      value = NumericKeypad.apply(
        value,
        key,
        whole: onPrice ? 10 : 5,
        decimals: onPrice ? 2 : 3,
      );
      replace = false;
      if (onPrice) {
        price = value;
      } else {
        quantity = value;
      }
    });
  }

  void hold(String raw) {
    recent = raw;
    cooldown?.cancel();
    cooldown = Timer(Motion.rescan, () => recent = null);
  }

  // Com os dados completos o produto entra direto; faltando algo, abre o manual.
  Future<void> read(String raw, ProductCode? result) async {
    if (saving || mode != _Mode.scan) return;
    final repeated = raw == recent;
    hold(raw);
    if (repeated) return;
    final known = result == null ? null : widget.carts.lookup(result.value);
    // Produto por quilo depende do peso, que o código não informa.
    if (known != null && !known.weight) {
      saving = true;
      final ok = await widget.submit(
        CartLine(
          known.name,
          1,
          known.price,
          barcode: result!.value,
          format: result.format,
        ),
      );
      if (!mounted) return;
      setState(() {
        saving = false;
        added = ok ? S.addedItem(known.name) : null;
      });
      return;
    }
    if (result == null) message(context, S.invalidCode);
    setState(() {
      code = result;
      name.text = known?.name ?? '';
      quantity = '1';
      price = known == null ? '' : decimal(known.price);
      weight = known?.weight ?? false;
      onName = known == null;
      // Falta o peso do produto por quilo; nos outros, o preço.
      onPrice = !weight;
      replace = true;
      added = null;
      mode = _Mode.manual;
      fromScan = true;
      source = raw;
    });
  }

  Future<void> save() async {
    if (saving) return;
    String complete(String value) => value.replaceFirst(RegExp(r',$'), '');
    final units = parseQuantity(complete(quantity));
    final amount = parseCents(complete(price));
    // Produto com código vai para o catálogo, por isso precisa de um nome de verdade.
    final missingName = code != null && name.text.trim().isEmpty;
    if (missingName || units == null || amount == null) {
      message(
        context,
        missingName
            ? S.required
            : units == null
            ? S.invalidQuantity
            : S.invalidMoney,
      );
      return;
    }
    final title = name.text.trim();
    final line = CartLine(
      title.isEmpty ? S.itemNumber(widget.itemCount + 1) : title,
      1,
      amount,
      milli: units,
      barcode: code?.value,
      format: code?.format,
      weight: weight,
    );
    setState(() => saving = true);
    final ok = await widget.submit(line);
    if (!mounted) return;
    setState(() {
      saving = false;
      if (!ok) return;
      // O produto recém-digitado ainda pode estar diante da câmera.
      if (fromScan && source != null) hold(source!);
      code = null;
      name.clear();
      quantity = '1';
      price = '';
      weight = false;
      onName = false;
      onPrice = true;
      replace = true;
      if (fromScan) mode = _Mode.scan;
      fromScan = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Com outra tela por cima, a câmera é desligada.
    final visible = ModalRoute.isCurrentOf(context) ?? true;
    final separator = decimalSeparator(widget.currency);
    String shown(String value) => value.replaceAll(',', separator);
    final content = switch (mode) {
      null => const SizedBox(width: double.infinity),
      _Mode.scan => Column(
        mainAxisSize: MainAxisSize.min,
        spacing: Gap.xs,
        children: [
          ClipRRect(
            borderRadius: Corners.field,
            child: Builder(
              // A câmera desliga assim que a aba começa a sair.
              builder: (context) =>
                  visible && TickerMode.valuesOf(context).enabled
                  ? CartScanner(onRead: read)
                  : const SizedBox(height: Dim.scannerHeight),
            ),
          ),
          AppText(
            added ?? S.scanGuide,
            style: Type.small,
            muted: added == null,
          ),
        ],
      ),
      _Mode.manual => Column(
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
          field(
            S.itemName,
            name,
            bare: true,
            onTap: () => setState(() => onName = true),
          ),
          Row(
            spacing: Gap.xs,
            children: [
              Expanded(
                flex: 3,
                child: KeypadField(
                  key: const ValueKey(S.quantity),
                  label: S.quantityShort,
                  value: shown(quantity),
                  active: !onName && !onPrice,
                  onTap: () => focus(false),
                ),
              ),
              // Mostra a unidade atual; o toque alterna entre unidade e quilo.
              letterAction(
                S.unitToggle,
                weight ? S.kg : S.un,
                () => setState(() => weight = !weight),
              ),
              // O preço leva mais largura para o valor com a moeda não quebrar.
              Expanded(
                flex: 4,
                child: KeypadField(
                  key: ValueKey(weight ? S.pricePerKg : S.unitPrice),
                  label: weight ? S.pricePerKg : S.unitPrice,
                  prefix: currencySymbol(widget.currency),
                  value: price.isEmpty ? shown('0,00') : shown(price),
                  active: !onName && onPrice,
                  onTap: () => focus(true),
                ),
              ),
              sendAction(S.addItem, saving ? null : save),
            ],
          ),
          SlideSwitcher(
            index: onName ? 0 : 1,
            child: onName
                ? LetterKeypad(controller: name, onDone: () => focus(onPrice))
                : NumericKeypad(separator: separator, onKey: type),
          ),
        ],
      ),
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: SingleChildScrollView(
            child: SlideSwitcher(
              index: mode?.index,
              child: mode == null
                  ? content
                  : Padding(
                      padding: Pad.tile.copyWith(bottom: 0),
                      child: content,
                    ),
            ),
          ),
        ),
        Padding(
          padding: Pad.tile,
          child: picker(
            const [S.cartManual, S.cartScan],
            mode?.index ?? -1,
            (i) => select(_Mode.values[i]),
          ),
        ),
      ],
    );
  }
}
