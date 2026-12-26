import 'package:flutter_test/flutter_test.dart';
import 'package:soma/features/shopping/receipt/receipt_document.dart';
import 'package:soma/features/shopping/receipt/receipt_parser_service.dart';

Map<String, dynamic> read(String text) {
  final rows = text.trim().split('\n');
  return ReceiptDocument.build(rows, ReceiptParserService.parseRows(rows));
}

void main() {
  // Chave montada com dígito verificador válido.
  const body = '3526121234567800019565001000000123100000123';
  final key = [for (var d = 0; d < 10; d++) '$body$d']
      .firstWhere(ReceiptDocument.isAccessKey);

  test('NFC-e completa no formato estruturado', () {
    final grouped = [for (var i = 0; i < 44; i += 4) key.substring(i, i + 4)]
        .join(' ');
    final doc = read('''
MERCADINHO BOM PRECO
BOM PRECO COMERCIO DE ALIMENTOS LTDA
CNPJ: 12.345.678/0001-95 IE: 123.456.789.110
RUA DAS FLORES, 123, CENTRO, SAO PAULO - SP
CEP 01234-567 TEL (11) 4224-2150
DANFE NFC-e Documento Auxiliar da Nota Fiscal de Consumidor Eletronica
CODIGO DESCRICAO QTD UN VL UNIT VL TOTAL
001 7891000100103 ARROZ TIPO 1 5KG
2 UN X 25,90 51,80
002 LEITE INTEGRAL 1L
3 UN X 4,50 13,50
DESCONTO ITEM -1,50
003 BANANA PRATA
1,250 KG X 5,99 7,49
QTD. TOTAL DE ITENS 3
VALOR TOTAL R\$ 71,29
DINHEIRO 50,00
CARTAO DE DEBITO 30,00
VALOR PAGO 80,00
TROCO 8,71
CONSUMIDOR CPF: 123.456.789-09
EMISSAO 26/12/2026 13:38:47
Protocolo de Autorizacao 135260000000001 26/12/2026 13:38:59
$grouped
''');
    expect(doc['documentType'], 'NFC-e');
    expect(doc['accessKey'], key);
    expect(doc['series'], '1');
    expect(doc['documentNumber'], '123');
    expect(doc['authorizationProtocol'], '135260000000001');
    expect(doc['issuedAt'], '2026-12-26T13:38:47');
    final merchant = doc['merchant'] as Map;
    expect(merchant['cnpj'], '12345678000195');
    expect(merchant['stateRegistration'], '123456789110');
    expect(merchant['phone'], '(11) 4224-2150');
    expect(merchant['address'], {
      'street': 'RUA DAS FLORES',
      'number': '123',
      'district': 'CENTRO',
      'city': 'SAO PAULO',
      'state': 'SP',
      'zipCode': '01234567',
    });
    expect(doc['consumer'], {'cpf': '12345678909', 'cnpj': null});
    final items = doc['items'] as List;
    expect(items, hasLength(3));
    expect(items[0]['barcode'], '7891000100103');
    expect(items[0]['description'], 'ARROZ TIPO 1 5KG');
    expect(items[0]['quantity'], 2);
    expect(items[1]['grossAmount'], 13.5);
    expect(items[1]['discount'], 1.5);
    expect(items[1]['netAmount'], 12);
    expect(items[2]['unit'], 'KG');
    final totals = doc['totals'] as Map;
    expect(totals['itemCount'], 3);
    expect(totals['total'], 71.29);
    expect(totals['paidAmount'], 80);
    expect(totals['change'], 8.71);
    expect(totals['shipping'], isNull);
    expect(doc['payments'], [
      {'method': 'cash', 'amount': 50},
      {'method': 'debitCard', 'amount': 30},
    ]);
    expect((doc['validation'] as Map)['isConsistent'], isTrue);
  });

  test('Ausente é nulo, e o que foi deduzido fica marcado', () {
    final doc = read('PAO FRANCES 2,00');
    final item = (doc['items'] as List).single;
    expect(item['quantity'], isNull);
    expect(item['unitPrice'], isNull);
    expect(item['netAmount'], 2);
    expect(doc['documentType'], isNull);
    expect(doc['issuedAt'], isNull);
    expect((doc['totals'] as Map)['total'], isNull);
    expect((doc['validation'] as Map)['isConsistent'], isNull);
  });

  test('Preço com três casas e unidade desconhecida são preservados', () {
    final item =
        (read('GASOLINA\n10,000 LTS X 5,899 58,99')['items'] as List).single;
    expect(item['unitPrice'], 5.899);
    expect(item['unit'], 'LTS');
    expect(item['requiresReview'], isFalse);
  });
}
