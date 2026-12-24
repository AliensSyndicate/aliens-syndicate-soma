import 'package:flutter_test/flutter_test.dart';
import 'package:soma/features/shopping/receipt/receipt_qr_service.dart';

void main() {
  test('isReceiptQr aceita apenas links governamentais (.gov.br)', () {
    expect(
      ReceiptQrService.isReceiptQr(
        'https://www.nfce.fazenda.sp.gov.br/qrcode?p=35260312345678000190650010000001231000001234|2|1|1|abc',
      ),
      isTrue,
    );
    expect(
      ReceiptQrService.isReceiptQr(
        'http://nfce.fazenda.rj.gov.br/consulta?p=33260312345678000190650010000001231000001234',
      ),
      isTrue,
    );
    expect(ReceiptQrService.isReceiptQr('https://example.com/nfce'), isFalse);
    expect(ReceiptQrService.isReceiptQr('7891000100103'), isFalse);
    expect(ReceiptQrService.isReceiptQr('00020126580014br.gov.bcb.pix'), isFalse);
  });

  test('fingerprint extrai a chave de 44 dígitos da NFC-e', () {
    const key = '35260312345678000190650010000001231000001234';
    expect(
      ReceiptQrService.fingerprint(
        'https://www.nfce.fazenda.sp.gov.br/qrcode?p=$key|2|1|1|abc',
      ),
      key,
    );
  });

  test('parseHtml interpreta layout padrão SVRS/SP com itens, data e totais', () {
    const html = '''
      <html>
        <body>
          <div id="conteudo">
            <div class="txtCenter">
              <div id="u20" class="txtTopo">SUPERMERCADO MODELO LTDA</div>
            </div>
            <table id="tabResult">
              <tr id="Item + 1">
                <td>
                  <span class="txtTit">ARROZ TIPO 1 5KG</span>
                  <span class="RCod">(Código: 12345)</span>
                  <span class="Rqtd"><strong>Qtde.:</strong>2</span>
                  <span class="RUN"><strong>UN: </strong>UN</span>
                  <span class="RvlUnit"><strong>Vl. Unit.:</strong> 24,90</span>
                </td>
                <td><span class="valor">49,80</span></td>
              </tr>
              <tr id="Item + 2">
                <td>
                  <span class="txtTit">BANANA PRATA</span>
                  <span class="Rqtd"><strong>Qtde.:</strong>0,750</span>
                  <span class="RUN"><strong>UN: </strong>KG</span>
                  <span class="RvlUnit"><strong>Vl. Unit.:</strong> 8,00</span>
                </td>
                <td><span class="valor">6,00</span></td>
              </tr>
            </table>
            <div id="totalNota">
              <div id="linhaTotal"><label>Valor total R\$:</label><span class="totalNumb">55,80</span></div>
              <div id="linhaTotal"><label>Descontos R\$:</label><span class="totalNumb">2,00</span></div>
              <div id="linhaTotal"><label>Valor a pagar R\$:</label><span class="totalNumb txtMax">53,80</span></div>
            </div>
            <div id="infos">
              <li>Emissão: 15/03/2026 14:22:10</li>
            </div>
          </div>
        </body>
      </html>
    ''';

    final receipt = ReceiptQrService.parseHtml(html);
    expect(receipt.store, 'Supermercado Modelo Ltda');
    expect(receipt.date, DateTime(2026, 3, 15));
    expect(receipt.total, 5380);
    expect(receipt.discount, 200);
    expect(receipt.items, hasLength(2));

    expect(receipt.items[0].name, 'Arroz Tipo 1 5kg');
    expect(receipt.items[0].units, 2000);
    expect(receipt.items[0].unit, 'UN');
    expect(receipt.items[0].unitPrice, 2490);
    expect(receipt.items[0].total, 4980);

    expect(receipt.items[1].name, 'Banana Prata');
    expect(receipt.items[1].units, 750);
    expect(receipt.items[1].unit, 'KG');
    expect(receipt.items[1].unitPrice, 800);
    expect(receipt.items[1].total, 600);
  });

  test('parseHtml interpreta layout MG (#myTable)', () {
    const html = '''
      <html>
        <body>
          <table>
            <thead>
              <tr><th class="text-center"><b>PADARIA SOL NASCENTE</b></th></tr>
            </thead>
          </table>
          <table>
            <tbody id="myTable">
              <tr>
                <td><h7>PAO FRANCES</h7> (Código: 10)</td>
                <td>Qtde total de ítens: 0,5000</td>
                <td>UN: KG</td>
                <td>Valor total R\$: R\$ 9,50</td>
              </tr>
            </tbody>
          </table>
          <p>Valor a pagar R\$: 9,50</p>
          <p>Data de Emissão: 20/04/2026</p>
        </body>
      </html>
    ''';

    final receipt = ReceiptQrService.parseHtml(html);
    expect(receipt.store, 'Padaria Sol Nascente');
    expect(receipt.date, DateTime(2026, 4, 20));
    expect(receipt.total, 950);
    expect(receipt.items.single.name, 'Pao Frances');
    expect(receipt.items.single.units, 500);
    expect(receipt.items.single.unit, 'KG');
    expect(receipt.items.single.total, 950);
  });
}
