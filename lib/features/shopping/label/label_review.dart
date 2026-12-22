import 'package:flutter/material.dart';

import '../../../design/ui.dart';
import '../../finance/domain/money.dart';
import 'label_validator.dart';
import 'measurement.dart';
import 'scanned_product.dart';

String decimalContent(int milli) =>
    Measurement(milli, MeasureUnit.un).label.split(' ').first;

/// Conteúdo lido da etiqueta e avisos, recalculados a cada correção.
class LabelReview extends StatelessWidget {
  final ScannedProduct product;
  final String currency, contentValue;
  final int? price;
  final Measurement? measurement;
  final MeasureUnit unit;
  final bool active;
  final VoidCallback onContent, onUnit;
  final ValueChanged<int> onPrice;
  const LabelReview({
    super.key,
    required this.product,
    required this.currency,
    required this.price,
    required this.measurement,
    required this.contentValue,
    required this.unit,
    required this.active,
    required this.onContent,
    required this.onUnit,
    required this.onPrice,
  });

  @override
  Widget build(BuildContext context) {
    final current = ScannedProduct(
      name: product.name,
      price: price,
      measurement: measurement,
      informed: product.informed,
      byWeight: product.byWeight,
    );
    final issues = LabelValidator.validate(current);
    final size = measurement, informed = product.informed;
    final perUnit = price == null || size == null
        ? null
        : MeasurementNormalizer.unitPrice(price!, size.totalMicro);
    String per(int cents) => S.perUnit(
      money(cents, currency),
      informed != null && informed.referenceMicro != 1000000
          ? '100 ${informed.dimension == Dimension.weight ? 'g' : 'ml'}'
          : size!.unit.reference,
    );
    final warnings = [
      if (product.name == null) S.labelNoName,
      if (issues.contains(LabelIssue.noPrice)) S.labelNoPrice,
      if (issues.contains(LabelIssue.noQuantity)) S.labelNoContent,
      if (product.currency != null && product.currency != currency)
        S.otherCurrency(product.currency!),
      if (issues.contains(LabelIssue.inconsistent))
        S.mismatch(
          per(informed!.cents),
          per(LabelValidator.computed(current)!),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Gap.xs,
      children: [
        const AppText(S.checkLabel, style: Type.small, muted: true),
        for (final warning in warnings) ErrorLabel(warning),
        if (product.options.length > 1) ...[
          const AppText(S.choosePrice, style: Type.small),
          Wrap(
            spacing: Gap.xs,
            runSpacing: Gap.xs,
            children: [
              for (final option in product.options)
                outlineAction(
                  title:
                      '${S.priceKinds[option.kind.index]} ${money(option.cents, currency)}',
                  onPressed: () => onPrice(option.cents),
                ),
            ],
          ),
        ],
        if (!product.byWeight)
          Row(
            spacing: Gap.xs,
            children: [
              Expanded(
                child: KeypadField(
                  key: const ValueKey(S.content),
                  label: S.content,
                  prefix: (product.measurement?.items ?? 1) > 1
                      ? '${product.measurement!.items} x'
                      : null,
                  value: contentValue,
                  active: active,
                  onTap: onContent,
                ),
              ),
              letterAction(S.contentUnit, unit.label, onUnit),
              if (perUnit != null)
                Expanded(
                  child: AppText(
                    S.perUnit(money(perUnit, currency), size!.unit.reference),
                    style: Type.small,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
