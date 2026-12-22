import 'package:flutter/material.dart';

import '../../../design/ui.dart';
import '../../finance/domain/money.dart';
import '../cart.dart';
import 'receipt_model.dart';

/// Edita um item lido; com [item] nulo, cria um novo.
Future<void> editReceiptItem(
  BuildContext context, {
  required String currency,
  required int key,
  ReceiptItemModel? item,
  required ValueChanged<ReceiptItemModel> save,
  VoidCallback? remove,
}) => sheet<void>(
  context,
  title: item == null ? S.addItem : S.editItem,
  child: _ItemForm(currency, key, item, save, remove),
);

class _ItemForm extends StatefulWidget {
  final String currency;
  final int itemKey;
  final ReceiptItemModel? item;
  final ValueChanged<ReceiptItemModel> save;
  final VoidCallback? remove;
  const _ItemForm(
    this.currency,
    this.itemKey,
    this.item,
    this.save,
    this.remove,
  );
  @override
  State<_ItemForm> createState() => _ItemFormState();
}

class _ItemFormState extends State<_ItemForm> {
  late final name = TextEditingController(text: widget.item?.name);
  late final quantity = TextEditingController(
    text: CartLine('-', 1, 0, milli: widget.item?.units ?? 1000).quantity,
  );
  late final price = TextEditingController(
    text: widget.item == null ? '' : decimal(widget.item!.price),
  );
  late final total = TextEditingController(
    text: widget.item == null ? '' : decimal(widget.item!.total),
  );
  // Muda para o campo do total redesenhar o valor recalculado.
  int revision = 0;

  @override
  void dispose() {
    for (final c in [name, quantity, price, total]) {
      c.dispose();
    }
    super.dispose();
  }

  void recalculate(String _) {
    final units = parseQuantity(quantity.text);
    final cents = parseCents(price.text);
    setState(() {
      if (units == null || cents == null) return;
      total.text = decimal((units * cents + 500) ~/ 1000);
      revision++;
    });
  }

  void save() {
    final units = parseQuantity(quantity.text);
    final value = parseCents(total.text);
    final title = name.text.trim();
    if (title.isEmpty || units == null || value == null) return;
    final cents = parseCents(price.text);
    widget.save(
      widget.item?.copyWith(
            name: title,
            units: units,
            unitPrice: cents,
            total: value,
            doubts: const {},
          ) ??
          ReceiptItemModel(
            key: widget.itemKey,
            name: title,
            units: units,
            unitPrice: cents,
            total: value,
          ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final valid =
        name.text.trim().isNotEmpty &&
        parseQuantity(quantity.text) != null &&
        parseCents(total.text) != null;
    return stack([
      field(
        S.itemName,
        name,
        required: true,
        onChanged: (_) => setState(() {}),
      ),
      field(S.quantity, quantity, number: true, onChanged: recalculate),
      field(
        S.unitPrice,
        price,
        currency: widget.currency,
        onChanged: recalculate,
      ),
      KeyedSubtree(
        key: ValueKey(revision),
        child: field(
          S.itemTotal,
          total,
          currency: widget.currency,
          onChanged: (_) => setState(() {}),
        ),
      ),
      SaveButton(onPressed: valid ? save : null),
      if (widget.remove != null)
        textAction(
          title: S.removeItem,
          destructive: true,
          onPressed: () {
            widget.remove!();
            Navigator.pop(context);
          },
        ),
    ]);
  }
}
