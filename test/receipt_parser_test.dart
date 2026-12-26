import 'package:flutter_test/flutter_test.dart';
import 'package:soma/features/shopping/cart.dart';
import 'package:soma/features/shopping/label/scanned_product.dart';
import 'package:soma/features/shopping/receipt/receipt_draft.dart';
import 'package:soma/features/shopping/receipt/receipt_model.dart';
import 'package:soma/features/shopping/receipt/receipt_parser_service.dart';
import 'package:soma/features/shopping/receipt/receipt_validation_service.dart';

ReceiptModel read(String text) =>
    ReceiptParserService.parseRows(text.trim().split('\n'));

List<LabelLine> photo(String text) => [
  for (final (i, line) in text.trim().split('\n').indexed)
    LabelLine(line, 0, i * 30, line.length * 10, 20),
];

/// Nome, quantidade em milésimos, unidade, preço unitário e total.
List<Object?> summary(ReceiptItemModel i) => [
  i.name,
  i.units,
  i.unit,
  i.price,
  i.total,
];

void main() {
  test('Exemplos de formatos com quantidade e preço em outra linha', () {
    final receipt = read('''
ARROZ TIPO 1 5KG
2 UN X 24,90 49,80
LEITE INTEGRAL 1L
3 UN X 5,99 17,97
BANANA PRATA
1,250 KG X 6,99 8,74
COCA COLA 2L 9,99
''');
    expect(receipt.items.map(summary), [
      ['Arroz Tipo 1 5kg', 2000, 'UN', 2490, 4980],
      ['Leite Integral 1L', 3000, 'UN', 599, 1797],
      ['Banana Prata', 1250, 'KG', 699, 874],
      ['Coca Cola 2L', 1000, 'UN', 999, 999],
    ]);
    expect(receipt.items.expand((i) => i.doubts), isEmpty);
  });

  test('Cupom NFC-e completo ignora dados que não interessam', () {
    final receipt = read('''
MERCADINHO BOM PRECO
SILVA E SOUZA COMERCIO DE ALIMENTOS LTDA
CNPJ: 12.345.678/0001-90 IE: 123.456.789
RUA DAS FLORES, 123 - CENTRO
DANFE NFC-e Documento Auxiliar da Nota Fiscal
CODIGO DESCRICAO QTD UN VL UNIT VL TOTAL
001 7891000100103 LEITE MOCA 395G 2 UN 7,49 14,98
002 7896005800010 CAFE TORRADO 500G
1 UN X 18,90 18,90 F
QTD. TOTAL DE ITENS 2
VALOR TOTAL R\$ 33,88
FORMA DE PAGAMENTO VALOR PAGO
DINHEIRO 50,00
TROCO R\$ 16,12
Trib. aprox. R\$ 4,50 Federal (IBPT)
NFC-e 000123 Serie 1 Emissao: 15/03/2026 10:22:31
''');
    expect(receipt.store, 'Mercadinho Bom Preco');
    expect(receipt.date, DateTime(2026, 3, 15));
    expect(receipt.items.map(summary), [
      ['Leite Moca 395g', 2000, 'UN', 749, 1498],
      ['Cafe Torrado 500g', 1000, 'UN', 1890, 1890],
    ]);
    expect(receipt.total, 3388);
    expect(ReceiptValidationService.check(receipt).diverges, isFalse);
  });

  test('Restaurante com quantidade à esquerda e taxa de serviço', () {
    final receipt = read('''
Nome Fantasia: Cantina da Praça
2 X PIZZA MARGHERITA 90,00
1 X SUCO DE UVA R\$ 12,50
SERVICO 10% 10,25
TOTAL R\$ 112,75
05-01-26
''');
    expect(receipt.store, 'Cantina da Praça');
    expect(receipt.date, DateTime(2026, 1, 5));
    expect(receipt.items.map(summary), [
      ['Pizza Margherita', 2000, 'UN', 4500, 9000],
      ['Suco De Uva', 1000, 'UN', 1250, 1250],
    ]);
    expect(receipt.surcharge, 1025);
    expect(ReceiptValidationService.check(receipt).diverges, isFalse);
  });

  test('Dezenas de produtos, ponto decimal e separador de milhar', () {
    final receipt = read(
      [
        for (var i = 1; i <= 40; i++) 'PRODUTO ${'AB' * (i % 3 + 1)} $i.50',
        'GELADEIRA 1.299,90',
      ].join('\n'),
    );
    expect(receipt.items, hasLength(41));
    expect(receipt.items.first.total, 150);
    expect(receipt.items.last.total, 129990);
  });

  test('Descrição em várias linhas', () {
    final item = read('''
BISCOITO RECHEADO
SABOR CHOCOLATE 130G
2 UN X 3,00 6,00
''').items.single;
    expect(item.name, 'Biscoito Recheado Sabor Chocolate 130g');
    expect(item.total, 600);
  });

  test('Valor sem nome legível entra para o usuário completar', () {
    final receipt = read('''
ITEM COD DESCRICAO QTD UN VL UNIT VL ITEM
001 7891000100103
1,0 UN X 10,39 10,39
TOTAL 10,39
''');
    final item = receipt.items.single;
    expect(summary(item), ['', 1000, 'UN', 1039, 1039]);
    expect(item.doubts, contains(ReceiptField.name));
    expect(item.toCartLine('Item 1').name, 'Item 1');
  });

  test('NFC-e de mercado com tributo entre parênteses', () {
    final receipt = read('''
# CODIGO DESCRICAO QTDE UN VL UNIT VL TOTAL
001 00012345 PAO DE FORMA 1,000 un x 9,29 (2,36) 9,29
002 00012346 TOMATE 1,330 kg x 12,49 (4,34) 16,61
Qtde. total de itens 2
''');
    expect(receipt.items.map(summary), [
      ['Pao De Forma', 1000, 'UN', 929, 929],
      ['Tomate', 1330, 'KG', 1249, 1661],
    ]);
  });

  test('NFC-e de restaurante com itens sem cobrança', () {
    final receipt = read('''
# Código Descrição Qtde Un Valor unit. Valor total
001 00000000000105 GRELHADO DE CARNE
2 UN X 45,90 91,80
002 00000000000076 FEIJAO
2 UN x 0,00 0,00
003 00000000000107 GRELHADO DE FRANGO
1 UH X 30,90 30,90
Qtde. total de itens 003
Valor total R\$ 122,70
''');
    expect(receipt.items.map(summary), [
      ['Grelhado De Carne', 2000, 'UN', 4590, 9180],
      ['Feijao', 2000, 'UN', 0, 0],
      ['Grelhado De Frango', 1000, 'UN', 3090, 3090],
    ]);
    expect(ReceiptValidationService.check(receipt).diverges, isFalse);
  });

  test('Total mal lido e repetido não vira item', () {
    final receipt = read('''
001 00000000000105 GRELHADO DE CARNE
2 UN X 45,90 91,80
C02 O0000000000107 FILE DE FRANGO
1 UN X 30,90 30,90
Utte. total de ltavo
Valor tatml R\$ 122,70
VALOR PEG R\$ 122,70
Tartao le Crédito 122,70
122,70
''');
    expect(receipt.items.map((i) => i.name), [
      'Grelhado De Carne',
      'File De Frango',
    ]);
    expect(receipt.total, 12270);
  });

  test('Soma repetida sem rótulo legível é o total', () {
    final receipt = read('ARROZ 10,00\nFEIJAO 5,00\nXPTO 15,00\n15,00');
    expect(receipt.items.map((i) => i.total), [1000, 500]);
    expect(receipt.total, 1500);
  });

  test('Produtos repetidos continuam separados', () {
    final receipt = read('PAO FRANCES 2,00\nPAO FRANCES 2,00');
    expect(receipt.items, hasLength(2));
  });

  test('Total antes da linha de quantidade forma um item só', () {
    final item = read('ARROZ 5KG 49,80\n2 x 24,90').items.single;
    expect(summary(item), ['Arroz 5kg', 2000, 'UN', 2490, 4980]);
  });

  test('Desconto de item não é aplicado duas vezes', () {
    final gross = read('''
SABAO EM PO
1 UN X 20,00 20,00
DESCONTO ITEM -5,00
TOTAL 15,00
''');
    final net = read('''
SABAO EM PO
1 UN X 20,00 15,00
DESCONTO -5,00
TOTAL 15,00
''');
    for (final receipt in [gross, net]) {
      expect(receipt.items.single.total, 1500);
      expect(receipt.discount, 0);
      expect(ReceiptValidationService.check(receipt).diverges, isFalse);
    }
  });

  test('Desconto geral fica separado', () {
    final receipt = read('''
CARNE MOIDA 30,00
OVOS 12,00
SUBTOTAL 42,00
DESCONTO R\$ 2,00
VALOR A PAGAR R\$ 40,00
''');
    expect(receipt.items.map((i) => i.total), [3000, 1200]);
    expect(receipt.discount, 200);
    expect(receipt.total, 4000);
    expect(ReceiptValidationService.check(receipt).diverges, isFalse);
    expect(ReceiptValidationService.check(receipt).discount, 200);
    final cart = Cart(
      'Feira',
      items: [for (final i in receipt.items) i.toCartLine()],
    ).discounted(200);
    expect(cart.total, 4000);
    expect(Cart.read(cart.toJson()).total, 4000);
    expect(cart.withItems([]).discount, 0);
  });

  test('Desconto já aplicado nos itens não é abatido de novo', () {
    final receipt = read('OVOS 10,00\nDESCONTOS TOTAL 2,00\nTOTAL 10,00');
    expect(ReceiptValidationService.check(receipt).discount, 0);
  });

  test('Divergência entre a soma e o total', () {
    final check = ReceiptValidationService.check(
      read('CARNE MOIDA 30,00\nTOTAL R\$\n35,00'),
    );
    expect(check.computed, 3000);
    expect(check.difference, 500);
    expect(check.diverges, isTrue);
  });

  test('Erros comuns de OCR são corrigidos e sinalizados', () {
    final item = read('FEIJAO PRETO\n2 UN X 8, 5O 17,OO').items.single;
    expect(summary(item), ['Feijao Preto', 2000, 'UN', 850, 1700]);
    expect(item.doubts, contains(ReceiptField.total));
  });

  test('Valor ilegível não é inventado', () {
    final receipt = read('''
AZEITE EXTRA
1 UN X ??,??
MACARRAO 4,50
''');
    expect(receipt.items.map((i) => i.name), ['Macarrao']);
    expect(receipt.unread, 1);
  });

  test('Total calculado quando não impresso pede conferência', () {
    final item = read('TOMATE\n0,535 KG X 9,90').items.single;
    expect(item.total, 530);
    expect(item.doubts, {ReceiptField.total});
  });

  test('Colunas separadas pelo OCR voltam a formar uma linha', () {
    final rows = ReceiptParserService.assembleRows(const [
      LabelLine('9,99', 400, 2, 40, 20),
      LabelLine('COCA COLA 2L', 0, 0, 200, 20),
      LabelLine('AGUA 1,50', 0, 30, 200, 20),
    ]);
    expect(rows, ['COCA COLA 2L 9,99', 'AGUA 1,50']);
  });

  group('Partes da mesma nota', () {
    const first = '''
MERCADO CENTRAL
ARROZ TIPO 1
2 UN X 24,90 49,80
LEITE INTEGRAL
''';
    const second = '''
2 UN X 24,90 49,80
LEITE INTEGRAL
3 UN X 5,99 17,97
TOTAL 67,77
''';

    test('Trecho sobreposto entra uma vez só', () {
      final draft = ReceiptDraft()
        ..add(ReceiptScan('a', photo(first)))
        ..add(ReceiptScan('b', photo(second)));
      expect(draft.receipt.items.map((i) => i.total), [4980, 1797]);
      expect(draft.receipt.total, 6777);
    });

    test('A mesma foto é ignorada e as edições permanecem', () {
      final draft = ReceiptDraft()..add(ReceiptScan('a', photo(first)));
      expect(draft.add(ReceiptScan('a', photo(first))), isFalse);
      draft.put(draft.receipt.items.single.copyWith(name: 'Arroz Integral'));
      draft.add(ReceiptScan('b', photo(second)));
      expect(draft.receipt.items.map((i) => i.name), [
        'Arroz Integral',
        'Leite Integral',
      ]);
    });
  });

  test('Item do carrinho preserva o valor impresso', () {
    final line = read('BANANA\n1,250 KG X 6,99 8,73').items.single.toCartLine();
    expect(line.subtotal, 873);
    expect(CartLine.read(line.toJson()).subtotal, 873);
    final cart = Cart('Feira', purchased: DateTime(2026, 3, 15));
    expect(Cart.read(cart.toJson()).purchased, DateTime(2026, 3, 15));
  });
}
