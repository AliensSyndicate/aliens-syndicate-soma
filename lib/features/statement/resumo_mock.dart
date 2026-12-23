import '../finance/domain/dates.dart';
import '../finance/domain/ledger.dart';

bool previewCalendar = false;

// Prévia temporária em memória, sem gravação no Store.
Ledger calendarPreview(DateTime date, String currency, int mode) {
  final book = Ledger();
  final sunday = addDays(date, -(date.weekday % 7));
  DateTime at(int d) => DateTime(
    date.year,
    date.month,
    d.clamp(1, DateTime(date.year, date.month + 1, 0).day),
  );
  final entries = <(String, int, int, bool, String, int?)>[
    if (mode == 3) ...[
      ('Trade PETR4', 32500, 31, true, 'Investimentos', 31),
      ('Trade VALE3', 14850, 31, false, 'Investimentos', 31),
    ],
    ('Salário empresa', 890000, 5, true, 'Salário', 5),
    ('Aluguel', 215000, 10, false, 'Aluguel', 9),
    ('Condomínio', 48000, 10, false, 'Aluguel', 10),
    ('Energia', 27350, 12, false, 'Energia', 12),
    ('Internet fibra', 12990, 12, false, 'Internet', 11),
    ('Mercado semanal', 38420, 2, false, 'Mercado', 2),
    ('Mercado do mês', 126785, 15, false, 'Mercado', 14),
    ('Feira orgânica', 8750, 6, false, 'Mercado', 6),
    ('Restaurante', 15600, 13, false, 'Restaurante', 13),
    ('Gasolina', 31000, 7, false, 'Transporte', 7),
    ('Uber aeroporto', 8950, 19, false, 'Transporte', null),
    ('Academia', 11900, 28, false, 'Academia', 3),
    ('Consulta dentista', 42000, 8, false, 'Saúde', 8),
    ('Farmácia', 6780, 21, false, 'Saúde', 21),
    ('Streaming', 5590, 17, false, 'Assinaturas', 17),
    ('Curso online', 29900, 22, false, 'Educação', null),
    ('Presente amigo oculto', 15000, 18, false, 'Presentes', 18),
    ('Viagem praia', 184000, 26, false, 'Viagem', null),
    ('Freelance design', 240000, 20, true, 'Freelance', 20),
    ('Venda usados', 65000, 23, true, 'Vendas', 24),
    ('Reembolso plano saúde', 13200, 29, true, 'Saúde', null),
    ('Cartão fatura', 352000, 25, false, 'Cartão', 25),
  ];

  for (final (index, entry) in entries.indexed) {
    final (name, amount, due, income, category, paid) = entry;
    final when = switch (mode) {
      0 => date,
      1 => addDays(sunday, due % 7),
      _ => at(due),
    };
    book.create(
      Bill(
        name,
        amount,
        when,
        income: income,
        category: category,
        currency: currency,
      ),
      sourceId: 'preview-$mode-$index',
      settled: paid != null,
      today: mode == 3 ? at(paid ?? due) : when,
    );
  }
  return book;
}
