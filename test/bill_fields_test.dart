import 'package:flutter_test/flutter_test.dart';
import 'package:soma/features/finance/domain/ledger.dart';

void main() {
  test('Descrição, anotações e anexos sobrevivem ao JSON', () {
    final bill = Bill(
      'Aluguel',
      150000,
      DateTime(2026, 12, 10),
      description: 'Apto 12',
      notes: 'Pagar até dia 5.',
      attachments: const [Attachment('abc', 'contrato.pdf')],
    );
    final back = Bill.read(bill.toJson());
    expect(back.description, 'Apto 12');
    expect(back.notes, 'Pagar até dia 5.');
    expect(back.attachments.single.id, 'abc');
    expect(back.attachments.single.name, 'contrato.pdf');
  });

  test('Contas salvas antes dos novos campos continuam válidas', () {
    final old = Bill.read({
      'name': 'Internet',
      'amount': 9900,
      'due': DateTime(2026, 12, 1).toIso8601String(),
      'income': false,
      'currency': 'BRL',
      'category': '',
      'bank': '',
      'method': '',
      'reminder': null,
    });
    expect(old.description, '');
    expect(old.notes, '');
    expect(old.attachments, isEmpty);
  });
}
