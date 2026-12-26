import 'package:flutter/material.dart';

import '../../../design/ui.dart';
import '../../finance/domain/money.dart';
import '../cart.dart';
import '../row.dart';
import 'receipt_draft.dart';
import 'receipt_item_form.dart';
import 'receipt_model.dart';
import 'receipt_validation_service.dart';

/// Blocos da conferência, exibidos na própria lista do carrinho.
List<Widget> receiptReview(
  BuildContext context, {
  required ReceiptDraft draft,
  required String currency,
  required TextEditingController store,
  required TextEditingController date,
  // Carrinho que já tem itens mantém o próprio nome e data.
  required bool keepsName,
  required VoidCallback? confirm,
  required VoidCallback retake,
  required VoidCallback discard,
}) {
  final receipt = draft.receipt;
  final check = ReceiptValidationService.check(receipt);
  void edit(ReceiptItemModel item) => editReceiptItem(
    context,
    currency: currency,
    key: item.key,
    item: item,
    save: draft.put,
    remove: () => draft.remove(item.key),
  );
  return [
    const DashedLine(),
    stack([
      heading(S.receiptReview),
      if (draft.incomplete) const ErrorLabel(S.receiptUnread),
      const AppText(S.receiptEditHint, style: Type.small, muted: true),
      field(S.storeName, store, onChanged: draft.rename),
      field(
        S.purchaseDate,
        date,
        hint: S.dateFormat,
        keyboard: TextInputType.number,
        formatters: const [DateInputFormatter()],
        validate: (text) => parseInputDate(text) == null ? S.invalidDate : null,
        onChanged: (text) => draft.date(parseInputDate(text)),
      ),
      if (keepsName)
        const AppText(S.receiptKeepsName, style: Type.small, muted: true),
    ]),
    const SizedBox(height: Gap.m),
    for (final (i, item) in receipt.items.indexed)
      CartItemLine(
        key: ValueKey('receipt-${item.key}'),
        name: item.name.isEmpty ? S.itemNumber(i + 1) : item.name,
        quantity:
            '${CartLine('-', 1, 0, milli: item.units).quantity} ${(item.unit ?? S.un).toLowerCase()}',
        unit: money(item.price, currency),
        total: money(item.total, currency),
        pending: false,
        doubts: item.doubts,
        onTap: () => edit(item),
        decrease: () => item.units > 1000
            ? draft.put(_resized(item, item.units - 1000))
            : draft.remove(item.key),
        increase: () {
          if (item.units + 1000 < 100000000) {
            draft.put(_resized(item, item.units + 1000));
          }
        },
      ),
    panel(context, [
      if (check.diverges)
        Text(
          S.receiptDiverges,
          style: Type.small.copyWith(color: context.warning),
        ),
      if (receipt.total != null)
        pair(S.receiptTotal, money(receipt.total!, currency)),
      pair(S.computedTotal, money(check.computed, currency)),
      if (receipt.discount > 0)
        pair(S.generalDiscount, money(receipt.discount, currency)),
      if (receipt.surcharge > 0)
        pair(S.surcharge, money(receipt.surcharge, currency)),
      if (check.diverges)
        pair(
          S.difference,
          money(check.difference!.abs(), currency),
          color: context.warning,
        ),
    ]),
    const SizedBox(height: Gap.m),
    stack([
      SaveButton(label: S.confirmPurchase, onPressed: confirm),
      Wrap(
        alignment: WrapAlignment.center,
        children: [
          textAction(
            title: S.addItem,
            onPressed: () => editReceiptItem(
              context,
              currency: currency,
              key: draft.newKey(),
              save: draft.put,
            ),
          ),
          textAction(title: S.retake, onPressed: retake),
          textAction(
            title: S.discardReceipt,
            destructive: true,
            onPressed: discard,
          ),
        ],
      ),
    ]),
  ];
}

// O valor da nota acompanha a nova quantidade, mantendo os descontos.
ReceiptItemModel _resized(ReceiptItemModel item, int units) => item.copyWith(
  units: units,
  unitPrice: item.price,
  total: (item.total * units + item.units ~/ 2) ~/ item.units,
  doubts: const {},
);
