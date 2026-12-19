import 'package:flutter_test/flutter_test.dart';
import 'package:soma/features/finance/data/entry_codec.dart';
import 'package:soma/features/finance/domain/dates.dart';
import 'package:soma/features/finance/domain/ledger.dart';

void main() {
  test('divide o livro em um registro por atividade e remonta sem perda', () {
    final book = Ledger(
      categories: {'Casa': 1},
      cards: [
        {'name': 'Visa'},
      ],
      accounts: [
        {'name': 'Conta'},
      ],
    );
    book.create(Bill('Aluguel', 340000, DateTime(2026, 12, 10)));
    book.create(
      Bill('Carro', 90000, DateTime(2026, 12, 5)),
      frequency: Frequency.installment,
      parts: 3,
    );
    final parts = splitLedger(book);
    expect(parts.length, book.series.length + 1);
    expect(parts.containsKey(settingsKey), isTrue);
    final back = joinLedger(parts);
    expect(back.encode(), book.encode());
    expect(splitLedger(back), parts);
  });
}
