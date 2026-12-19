import 'package:flutter_test/flutter_test.dart';
import 'package:soma/features/finance/presentation/validation.dart';
import 'package:soma/design/date_formats.dart';

void main() {
  test('Valores monetários e saldo disponível', () {
    for (final text in [
      '0',
      '-1',
      '1,123',
      '2,',
      'abc',
      '1e4',
      '10000000000',
    ]) {
      expect(InputRules.amount(text), isNotNull, reason: text);
    }
    expect(InputRules.amount('0,00', allowZero: true), isNull);
    expect(InputRules.amount('1.234,56', maximum: 123456), isNull);
    expect(InputRules.amount('1.234,57', maximum: 123456), isNotNull);
  });

  test('Parcelas devem ser inteiras e ter ao menos um centavo', () {
    for (final text in ['1', '121', '2,5', '0x10', '-4']) {
      expect(InputRules.installments(text, 1000), isNotNull);
    }
    expect(InputRules.installments('2', 1), isNotNull);
    expect(InputRules.installments('120', 120), isNull);
  });

  test('Datas válidas, vencimento do cartão e limites de dia', () {
    expect(parseInputDate('29/02/2024'), DateTime(2024, 2, 29));
    for (final text in [
      '29/02/2025',
      '31/04/2026',
      '10/13/2026',
      '01/01/20',
      '00/12/2026',
    ]) {
      expect(parseInputDate(text), isNull);
    }
    expect(InputRules.expiry('12/30'), isNull);
    expect(InputRules.expiry('13/30'), isNotNull);
    expect(InputRules.day('05'), isNull);
    expect(InputRules.day('5'), isNotNull);
    expect(InputRules.day('32'), isNotNull);
    expect(InputRules.cardNumber('4111 1111 1111 1111'), isNull);
    expect(InputRules.cardNumber('4111 1111 1111 1112'), isNotNull);
    expect(InputRules.cardNumber('4111 1111'), isNotNull);
    expect(InputRules.holderName('MARIA S SILVA'), isNull);
    expect(InputRules.holderName('1234'), isNotNull);
    expect(InputRules.integer('32', max: 31), isNotNull);
    expect(InputRules.safeText('1234 5678 9012 3456'), isNotNull);
  });

  test('Percentuais de zero a cem', () {
    expect(InputRules.percentage('0'), isNull);
    expect(InputRules.percentage('100,00'), isNull);
    expect(InputRules.percentage('100,01'), isNotNull);
    expect(InputRules.percentage('1,234'), isNotNull);
  });
}
