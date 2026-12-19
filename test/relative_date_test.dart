import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:soma/design/date_formats.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  test('rotula datas relativas a hoje', () {
    final today = DateTime(2026, 10, 20);
    expect(relativeDate(DateTime(2026, 10, 20), today), 'Hoje');
    expect(relativeDate(DateTime(2026, 10, 19), today), 'Ontem');
    expect(relativeDate(DateTime(2026, 10, 21), today), 'Amanhã');
    expect(relativeDate(DateTime(2026, 10, 22), today), 'Quinta');
    expect(relativeDate(DateTime(2026, 10, 26), today), 'Segunda');
    expect(relativeDate(DateTime(2026, 11, 17), today), '17 de novembro');
    expect(
      relativeDate(DateTime(2027, 10, 17), today),
      '17 de outubro de 2027',
    );
  });
}
