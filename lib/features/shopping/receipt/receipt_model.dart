import '../cart.dart';
import '../label/scanned_product.dart';

/// Campo de um item cuja leitura pede conferência.
enum ReceiptField { name, quantity, price, total }

class ReceiptItemModel {
  /// Linha da nota em que o item começa; itens digitados recebem chave negativa.
  final int key;
  final String name;
  final String? unit;

  /// Quantidade em milésimos.
  final int units;
  final int? unitPrice;

  /// Valor líquido do item, em centavos.
  final int total;
  final Set<ReceiptField> doubts;

  /// Descrição como impressa, sem ajuste de maiúsculas.
  final String? description;
  final int? sequence;
  final String? code, barcode;

  /// Valor antes do desconto do item, e o desconto, em centavos.
  final int? grossAmount, discount;

  /// Preço unitário impresso em décimos de milésimo, para mais de duas casas.
  final int? exactPrice;

  /// Campos deduzidos pela leitura, e não impressos na nota.
  final Set<String> calculated;
  const ReceiptItemModel({
    required this.key,
    required this.name,
    required this.total,
    this.units = 1000,
    this.unit,
    this.unitPrice,
    this.doubts = const {},
    this.description,
    this.sequence,
    this.code,
    this.barcode,
    this.grossAmount,
    this.discount,
    this.exactPrice,
    this.calculated = const {},
  });

  int get price => unitPrice ?? (total * 1000 + units ~/ 2) ~/ units;

  ReceiptItemModel copyWith({
    String? name,
    int? units,
    int? unitPrice,
    int? total,
    Set<ReceiptField>? doubts,
    int? discount,
    int? grossAmount,
  }) => ReceiptItemModel(
    key: key,
    name: name ?? this.name,
    unit: unit,
    units: units ?? this.units,
    unitPrice: unitPrice ?? this.unitPrice,
    total: total ?? this.total,
    doubts: doubts ?? this.doubts,
    description: description,
    sequence: sequence,
    code: code,
    barcode: barcode,
    grossAmount: grossAmount ?? this.grossAmount,
    discount: discount ?? this.discount,
    exactPrice: unitPrice == null || unitPrice == this.unitPrice
        ? exactPrice
        : null,
    calculated: calculated,
  );

  /// [fallback] dá nome ao item que a leitura não identificou.
  CartLine toCartLine([String fallback = '']) => CartLine(
    name.isEmpty ? fallback : name,
    1,
    price,
    milli: units,
    unit: unit,
    // Fracionado conta como um único item no carrinho.
    weight: unit == 'KG' || units % 1000 != 0,
    total: total,
  );
}

class ReceiptModel {
  final String? store;
  final DateTime? date;
  final List<ReceiptItemModel> items;

  /// Valor final, desconto geral e acréscimos impressos, só para conferência.
  final int? total;
  final int discount, surcharge;

  /// Produtos percebidos na nota sem valor legível.
  final int unread;
  const ReceiptModel({
    this.store,
    this.date,
    this.items = const [],
    this.total,
    this.discount = 0,
    this.surcharge = 0,
    this.unread = 0,
  });
}

/// Resultado da leitura de uma nota fiscal (QR Code ou linhas reconhecidas).
class ReceiptScan {
  final String fingerprint;
  final List<LabelLine> lines;
  final bool blurred;
  final ReceiptModel? parsed;

  /// Conteúdo original do QR Code, quando lido.
  final String? qrCode;
  const ReceiptScan(
    this.fingerprint,
    this.lines, {
    this.qrCode,
    this.blurred = false,
    this.parsed,
  });

  bool get isEmpty => parsed != null ? parsed!.items.isEmpty : lines.isEmpty;
}
