import 'receipt_model.dart';

class ReceiptCheck {
  final int computed;

  /// Valor final impresso menos o esperado pelos itens; nulo sem total na nota.
  final int? difference;

  /// Desconto geral ainda não aplicado nos valores dos itens.
  final int discount;
  const ReceiptCheck(this.computed, this.difference, this.discount);
  bool get diverges => difference != null && difference != 0;
}

abstract final class ReceiptValidationService {
  static ReceiptCheck check(ReceiptModel receipt) {
    final computed = receipt.items.fold(0, (sum, item) => sum + item.total);
    final total = receipt.total;
    if (total == null) return ReceiptCheck(computed, null, receipt.discount);
    // O desconto impresso no rodapé pode já estar aplicado em cada item.
    if (total == computed + receipt.surcharge) {
      return ReceiptCheck(computed, 0, 0);
    }
    final expected = computed - receipt.discount + receipt.surcharge;
    return ReceiptCheck(computed, total - expected, receipt.discount);
  }
}
