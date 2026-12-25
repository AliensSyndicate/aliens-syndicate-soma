import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../design/ui.dart';
import '../finance/domain/money.dart';
import '../shopping/cart.dart';
import 'add_to_cart.dart';
import 'calculations.dart';
import 'copy.dart';
import 'results.dart';

class _Item {
  final quantity = TextEditingController(), price = TextEditingController();

  /// Preço em centavos e quantidade em milésimos; null se incompleto.
  ({int price, int quantity})? get value {
    final cents = parseCents(price.text), milli = parseQuantity(quantity.text);
    return cents == null || cents <= 0 || milli == null
        ? null
        : (price: cents, quantity: milli);
  }

  void dispose() {
    quantity.dispose();
    price.dispose();
  }
}

class UnitComparison extends StatefulWidget {
  static const mode = 3;
  final String currency;
  final CartStore? carts;
  final ValueNotifier<VoidCallback?>? cartAction;
  const UnitComparison({
    super.key,
    required this.currency,
    this.carts,
    this.cartAction,
  });
  @override
  State<UnitComparison> createState() => _UnitComparisonState();
}

class _UnitComparisonState extends State<UnitComparison> {
  var items = [_Item(), _Item()];
  // Removidos só são descartados no fim, depois que os campos saem da árvore.
  final removed = <_Item>[];

  @override
  void dispose() {
    for (final item in [...items, ...removed]) {
      item.dispose();
    }
    super.dispose();
  }

  List<({int number, ({int price, int quantity}) value, String size})>
  get filled => [
    for (final (i, item) in items.indexed)
      if (item.value case final value?)
        (number: i + 1, value: value, size: item.quantity.text),
  ];

  void update([VoidCallback? change]) {
    setState(change ?? () {});
    widget.cartAction?.value = widget.carts != null && filled.length >= 2
        ? includeInCart
        : null;
  }

  // A quantidade comparada é o tamanho da embalagem: entra uma só.
  void includeInCart() {
    final options = filled;
    final item = options[cheapest([for (final o in options) o.value]).first];
    addToCart(context, widget.carts!, widget.currency, (
      quantity: 1,
      price: item.value.price,
      total: item.value.price,
    ), '${S.itemNumber(item.number)} · ${item.size}');
  }

  Widget fields(int index, _Item item) => Column(
    key: ObjectKey(item),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: Gap.s,
    children: [
      heading(
        S.itemNumber(index + 1),
        items.length > 2
            ? action(
                Copy.removeItem,
                Symbols.remove,
                () => update(() {
                  items.remove(item);
                  removed.add(item);
                }),
              )
            : null,
      ),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Gap.s,
        children: [
          Expanded(
            child: field(
              S.quantity,
              item.quantity,
              number: true,
              formatters: [
                TextInputFormatter.withFunction(
                  (old, next) =>
                      RegExp(r'^\d{0,5}([.,]\d{0,3})?$').hasMatch(next.text)
                      ? next
                      : old,
                ),
              ],
              onChanged: (_) => update(),
            ),
          ),
          Expanded(
            child: field(
              Copy.itemPrice,
              item.price,
              number: true,
              currency: widget.currency,
              onChanged: (_) => update(),
            ),
          ),
        ],
      ),
    ],
  );

  Widget result(BuildContext context) {
    final filled = this.filled;
    if (filled.length < 2) return const Text(Copy.comparePrompt);
    final best = cheapest([for (final item in filled) item.value]);
    final title = best.length > 1
        ? Copy.tie
        : Copy.cheapestItem(filled[best.single].number);
    return onPanel(
      panel(context, [
        Semantics(
          liveRegion: true,
          child: Text(title, style: Type.lead.copyWith(color: context.success)),
        ),
        for (final (i, item) in filled.indexed)
          pair(
            best.contains(i)
                ? '${S.itemNumber(item.number)} · ${Copy.cheapest}'
                : S.itemNumber(item.number),
            // Centavos por milésimo: vezes 10 dá o valor de uma unidade.
            '${currencySymbol(widget.currency)} '
            '${number(item.value.price * 10 / item.value.quantity, 4)}',
            color: best.contains(i) ? context.success : null,
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: Gap.m,
    children: [
      const Text(Copy.sameUnit, style: Type.small),
      for (final (i, item) in items.indexed) fields(i, item),
      boxAction(
        title: Copy.addItem,
        onPressed: () => setState(() => items.add(_Item())),
        color: context.ink,
      ),
      result(context),
      boxAction(
        title: Copy.clear,
        onPressed: () {
          FocusScope.of(context).unfocus();
          update(() {
            removed.addAll(items);
            items = [_Item(), _Item()];
          });
        },
        color: context.error,
      ),
    ],
  );
}
