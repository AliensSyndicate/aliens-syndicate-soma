import 'package:flutter_test/flutter_test.dart';
import 'package:soma/features/shopping/label/label_parser.dart';
import 'package:soma/features/shopping/label/label_validator.dart';
import 'package:soma/features/shopping/label/measurement.dart';
import 'package:soma/features/shopping/label/scanned_product.dart';

LabelLine line(String text, double x, double y, double h, [double? w]) =>
    LabelLine(text, x, y, w ?? text.length * h * .5, h);

/// Uma linha abaixo da outra, todas do mesmo tamanho.
ScannedProduct parse(List<String> texts) => LabelParser.parse([
  for (final (i, t) in texts.indexed) line(t, 0, i * 60, 30),
]);

// Posições medidas numa etiqueta amarela real.
final coconut = [
  line('LEITE COCO MAIS COCO 500ML', 770, 155, 135, 1045),
  line('VL.APROX.TRIB.(IBPT)', 228, 355, 45, 620),
  line(r'R$3.35 - 3EF85C', 225, 410, 45, 475),
  line(r'PRECO LITRO R$ 22.000', 222, 492, 48, 660),
  line(r'R$', 760, 592, 95, 112),
  line('99,99', 952, 345, 325, 900),
  line('0 031510 011002', 168, 650, 38, 520),
  line('CAMPANHA 12345O', 70, 292, 350, 70),
  line('7896004401140', 130, 340, 300, 60),
];

void main() {
  test('Etiqueta real com preço grande, tributos e preço por litro', () {
    final p = LabelParser.parse(coconut);
    expect(p.name, 'LEITE COCO MAIS COCO');
    expect(p.measurement!.label, '500 ml');
    expect(p.price, 9999);
    expect(p.options, hasLength(1));
    expect(p.informed!.cents, 2200);
    expect(p.currency, 'BRL');
    expect(LabelValidator.computed(p), 19998);
    expect(LabelValidator.validate(p), [LabelIssue.inconsistent]);
  });

  // Textos e posições devolvidos pelo ML Kit num Galaxy S10 para a mesma etiqueta.
  test('Leitura alargada ganha da leitura direta no aparelho', () {
    final direct = LabelParser.parse([
      line('LEXTE COC0 NHIS CO0 50YL', 772, 148, 144, 1044),
      line(r'PRECO LITRO R$ 22.000', 224, 491, 50, 657),
      line('99.99', 952, 342, 376, 898),
    ]);
    final wide = LabelParser.parse([
      line('LEITE COCO MAIS COCO 500ML', 1153, 145, 147, 1582),
      line('UL_APROX TRIB.(IBPT)', 345, 347, 62, 927),
      line(r'R$3.35', 341, 404, 49, 284),
      line(r'PREC0 LITRO R$ 22.000', 371, 483, 61, 950),
      line('931 51 9"91 1 002', 346, 643, 54, 687),
      line('99. 99', 1628, 325, 398, 1206),
    ]);
    final best = direct.orBetter(wide);
    expect(best.name, 'LEITE COCO MAIS COCO');
    expect(best.measurement!.label, '500 ml');
    expect(best.price, 9999);
    expect(best.options, hasLength(1));
    expect(best.informed!.cents, 2200);
  });

  test('ML lido como M vira ml quando há preço por litro', () {
    final p = parse([
      'LEITE COCO MAIS COCO 500M',
      r'PRECO LITRO R$ 22.000',
      r'R$ 99,99',
    ]);
    expect(p.measurement!.label, '500 ml');
    expect(p.name, 'LEITE COCO MAIS COCO');
    expect(
      parse(['CABO FLEXIVEL 50M', r'R$ 89,90']).measurement!.label,
      '50 m',
    );
  });

  test('Etiqueta convencional e preço consistente por quilo', () {
    final p = parse([
      'CAFE TORRADO 250G',
      r'R$ 8,00',
      r'PRECO POR KG R$ 32,00',
    ]);
    expect(p.name, 'CAFE TORRADO');
    expect(p.price, 800);
    expect(LabelValidator.validate(p), isEmpty);
  });

  test('Promoção: de, por, clube e quantidade condicionada', () {
    final p = parse([
      'ARROZ TIPO 1 5KG',
      r'DE: R$ 29,90',
      r'POR: R$ 24,90',
      r'CLUBE R$ 22,90',
      r'LEVE 3 UN R$ 21,90 CADA',
    ]);
    expect(p.price, 2490);
    expect(p.measurement!.label, '5 kg');
    expect(
      {for (final o in p.options) o.kind: o.cents},
      {
        PriceKind.promotional: 2490,
        PriceKind.original: 2990,
        PriceKind.member: 2290,
        PriceKind.conditional: 2190,
      },
    );
    expect(LabelValidator.validate(p), contains(LabelIssue.severalPrices));
  });

  test('Parcelas e tributos não viram preço', () {
    final p = parse([
      'PANELA DE PRESSAO',
      r'R$ 120,00',
      r'3X DE R$ 40,00 SEM JUROS',
      r'TRIBUTOS APROX R$ 18,50',
    ]);
    expect(p.price, 12000);
    expect(p.options, hasLength(1));
  });

  test('Formas de quantidade e unidade', () {
    const cases = {
      '500ML': (1, 500000, MeasureUnit.ml),
      '500 ml': (1, 500000, MeasureUnit.ml),
      '1,5L': (1, 1500, MeasureUnit.l),
      '2 LT': (1, 2000, MeasureUnit.l),
      '2 litros': (1, 2000, MeasureUnit.l),
      '250G': (1, 250000, MeasureUnit.g),
      '1KG': (1, 1000, MeasureUnit.kg),
      '12UN': (1, 12000, MeasureUnit.un),
      '6 UND': (1, 6000, MeasureUnit.un),
      '30 CAPS': (1, 30000, MeasureUnit.capsules),
      '2M': (1, 2000, MeasureUnit.m),
      '50CM': (1, 50000, MeasureUnit.cm),
      '6 x 350 ml': (6, 350000, MeasureUnit.ml),
      '12 x 200 g': (12, 200000, MeasureUnit.g),
      '4 unidades de 100 g': (4, 100000, MeasureUnit.g),
      '5OOML': (1, 500000, MeasureUnit.ml),
    };
    for (final e in cases.entries) {
      final m = parse(['PRODUTO TESTE ${e.key}']).measurement!;
      expect((m.items, m.each, m.unit), e.value, reason: e.key);
    }
  });

  test('Preço por unidade de referência sem ponto flutuante', () {
    int unit(String size, int cents) => MeasurementNormalizer.unitPrice(
      cents,
      parse(['ITEM TESTE $size']).measurement!.totalMicro,
    )!;
    expect(unit('500ML', 1000), 2000);
    expect(unit('250G', 800), 3200);
    expect(unit('12UN', 2400), 200);
    expect(unit('6 x 350 ml', 2100), 1000);
  });

  test('Centavos separados, vírgulas, pontos e moeda ao lado', () {
    final split = LabelParser.parse([
      line('SABAO EM PO 1KG', 0, 0, 40),
      line(r'R$ 12', 0, 100, 120, 260),
      line('90', 270, 105, 55),
    ]);
    expect(split.price, 1290);
    expect(parse(['TV 50 POLEGADAS', r'R$ 1.999,90']).price, 199990);
    expect(parse(['SUCO UVA 1L', 'R\$ 7.49']).price, 749);
    expect(parse(['SUCO UVA 1L', 'RS 7,49']).price, 749);
    expect(parse(['SUCO UVA 1L', 'R\$ 1O,99']).price, 1099);
  });

  test('Vendido por peso', () {
    final p = parse(['BANANA PRATA KG', r'R$ 5,99']);
    expect(p.byWeight, isTrue);
    expect(p.name, 'BANANA PRATA');
    expect(p.price, 599);
  });

  test('Abreviação preservada e ausências ficam vazias', () {
    final noSize = parse(['BISC RECH CHOC NEG', r'R$ 3,49']);
    expect(noSize.name, 'BISC RECH CHOC NEG');
    expect(noSize.measurement, isNull);
    expect(LabelValidator.validate(noSize), [LabelIssue.noQuantity]);
    final noPrice = parse(['MACARRAO ESPAGUETE 500G']);
    expect(noPrice.price, isNull);
    expect(LabelValidator.validate(noPrice), [LabelIssue.noPrice]);
    expect(parse([]).isEmpty, isTrue);
  });

  test('Código de barras não vira preço nem quantidade', () {
    final p = parse([
      'OLEO DE SOJA 900ML',
      '7891000100103',
      r'R$ 6,79',
      'COD 12345',
    ]);
    expect(p.barcode, '7891000100103');
    expect(p.price, 679);
    expect(p.options, hasLength(1));
    expect(LabelParser.validEan('7891000100104'), isFalse);
  });
}
