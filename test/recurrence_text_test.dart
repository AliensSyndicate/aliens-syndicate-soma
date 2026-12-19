import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/domain/dates.dart';
import 'package:soma/features/finance/domain/ledger.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  String text(DateTime due, Frequency f, {int? end, int every = 1}) =>
      recurrenceText(
        Series(
          Bill('Aluguel', 1000, due),
          frequency: f,
          end: end,
          every: every,
        ),
      );

  test('descreve a repetição do cadastro', () {
    expect(text(DateTime(2026, 12, 4), Frequency.monthly), 'Todo dia 4');
    expect(text(DateTime(2026, 12, 3), Frequency.weekly), 'Toda quinta-feira');
    expect(text(DateTime(2026, 12, 5), Frequency.weekly), 'Todo sábado');
    expect(
      text(DateTime(2026, 12, 4), Frequency.yearly),
      'Todo dia 4 de dezembro',
    );
    expect(text(DateTime(2026, 12, 4), Frequency.daily), 'Todo dia');
    expect(
      text(DateTime(2026, 12, 4), Frequency.installment, end: 3),
      'Parcelado em 3x, todo dia 4',
    );
    expect(
      text(DateTime(2026, 12, 4), Frequency.once),
      '4 de dezembro de 2026',
    );
  });
}
