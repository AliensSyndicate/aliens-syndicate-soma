import 'package:soma/features/finance/data/store.dart';
import 'package:soma/features/finance/domain/dates.dart';
import 'package:soma/features/finance/domain/ledger.dart';

/// Dados fictícios do mês de [now] para testar Mês, Dia, Semana e Resumo.
/// Inclui recorrências, pagamentos totais e parciais, receitas e despesas
/// em vários dias, além de um lançamento em dólar que não deve aparecer.
Future<void> seedCalendarMock(Store store, DateTime now) async {
  DateTime at(int d) => DateTime(now.year, now.month, d);
  Series monthly(Bill bill) => Series(bill, frequency: Frequency.monthly);
  await store.write((book) {
    book.series.addAll([
      monthly(
        Bill('Salário', 620000, at(5), income: true, category: 'Salário'),
      ),
      monthly(Bill('Aluguel', 185000, at(10), category: 'Aluguel')),
      monthly(Bill('Energia', 21490, at(12), category: 'Energia')),
      monthly(Bill('Internet', 11990, at(12), category: 'Internet')),
      monthly(Bill('Academia', 9900, at(28), category: 'Academia')),
      monthly(Bill('Mercado', 84500, at(15), category: 'Mercado')),
      monthly(Bill('Freelance', 150000, at(20), income: true)),
      Series(Bill('Projeto extra', 90000, at(18), income: true)),
      Series(Bill('Dentista', 35000, at(3), category: 'Saúde')),
      Series(Bill('Seguro carro', 128900, at(22), category: 'Carro')),
      Series(Bill('Cartão fatura', 412000, at(25), category: 'Cartão')),
      Series(Bill('Venda usado', 45000, at(8), income: true)),
      Series(Bill('Conta em dólar', 5000, at(14), currency: 'USD')),
    ]);
    for (final id in ['Salário', 'Aluguel', 'Energia']) {
      final s = book.series.firstWhere((s) => s.base.name == id);
      book.settle('${s.id}/0', at(s.base.due.day));
    }
    final card = book.series.firstWhere((s) => s.base.name == 'Cartão fatura');
    book.pay(book.occurrence('${card.id}/0')!, 100000, at(24));
    final mercado = book.series.firstWhere((s) => s.base.name == 'Mercado');
    book.pay(book.occurrence('${mercado.id}/0')!, 40000, at(16));
    book.pay(book.occurrence('${mercado.id}/0')!, 10000, at(17));
  });
}
