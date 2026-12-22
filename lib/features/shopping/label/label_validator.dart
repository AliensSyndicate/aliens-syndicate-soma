import 'measurement.dart';
import 'scanned_product.dart';

abstract final class LabelValidator {
  /// Preço por unidade calculado na mesma referência impressa na etiqueta.
  static int? computed(ScannedProduct product) {
    final price = product.price, informed = product.informed;
    final size = product.measurement;
    if (price == null || size == null) return null;
    if (informed != null && informed.dimension != size.unit.dimension) {
      return null;
    }
    final perReference = MeasurementNormalizer.unitPrice(
      price,
      size.totalMicro,
    );
    if (perReference == null) return null;
    return (perReference * (informed?.referenceMicro ?? 1000000) / 1000000)
        .round();
  }

  static List<LabelIssue> validate(ScannedProduct product) {
    final informed = product.informed, value = computed(product);
    // Tolera o arredondamento da própria loja: um centavo ou 1%.
    final inconsistent =
        informed != null &&
        value != null &&
        (value - informed.cents).abs() >
            (informed.cents ~/ 100).clamp(1, 1 << 40);
    return [
      if (product.name == null) LabelIssue.noName,
      if (product.measurement == null && !product.byWeight)
        LabelIssue.noQuantity,
      if (product.price == null) LabelIssue.noPrice,
      if (product.options.length > 1) LabelIssue.severalPrices,
      if (inconsistent) LabelIssue.inconsistent,
    ];
  }
}
