import 'measurement.dart';

/// Linha reconhecida pelo OCR e sua posição na imagem.
class LabelLine {
  final String text;
  final double left, top, width, height;
  const LabelLine(this.text, this.left, this.top, this.width, this.height);
  double get right => left + width;
  double get bottom => top + height;
}

enum PriceKind { sale, promotional, original, member, conditional }

class PriceOption {
  final int cents;
  final PriceKind kind;
  const PriceOption(this.cents, this.kind);
}

/// Preço por unidade de medida impresso na etiqueta.
class InformedUnitPrice {
  final int cents, referenceMicro;
  final Dimension dimension;
  const InformedUnitPrice(this.cents, this.referenceMicro, this.dimension);
}

enum LabelIssue { noName, noQuantity, noPrice, severalPrices, inconsistent }

class ScannedProduct {
  final String? name, brand, currency, barcode;
  final Measurement? measurement;
  final int? price;
  final List<PriceOption> options;
  final InformedUnitPrice? informed;
  final bool byWeight;
  const ScannedProduct({
    this.name,
    this.brand,
    this.currency,
    this.barcode,
    this.measurement,
    this.price,
    this.options = const [],
    this.informed,
    this.byWeight = false,
  });

  bool get isEmpty => name == null && price == null && barcode == null;

  int get _found => [name, price, measurement, informed].nonNulls.length;

  /// A leitura com mais campos; no empate, a atual.
  ScannedProduct orBetter(ScannedProduct other) =>
      other._found > _found ? other : this;

  ScannedProduct copyWith({int? price, String? barcode}) => ScannedProduct(
    name: name,
    brand: brand,
    currency: currency,
    barcode: barcode ?? this.barcode,
    measurement: measurement,
    price: price ?? this.price,
    options: options,
    informed: informed,
    byWeight: byWeight,
  );
}
