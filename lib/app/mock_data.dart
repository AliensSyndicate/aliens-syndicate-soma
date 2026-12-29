import '../features/calculators/calculations.dart';
import '../features/calculators/simulations.dart';
import '../features/finance/data/store.dart';
import '../features/finance/domain/dates.dart';
import '../features/finance/domain/ledger.dart';
import '../features/shopping/cart.dart';

const _seedKey = 'mock_seed_v1';

/// Preenche contas, lançamentos, carrinhos e simulações uma única vez para validação de layout.
Future<void> seedMockData(Store store, CartStore carts) async {
  if (store.box.get(_seedKey) == '1') return;

  final today = day(DateTime.now());
  final currency = store.box.get('currency') ?? 'BRL';

  await store.write((book) {
    book.accounts.addAll([
      {
        'id': 'mock-acc-itau',
        'name': 'Conta principal',
        'bank': '341 - Itaú Unibanco',
        'type': 0,
        'agency': '0412',
        'number': '54892-1',
      },
      {
        'id': 'mock-acc-nubank',
        'name': 'Reserva diária',
        'bank': '260 - Nu Pagamentos',
        'type': 1,
        'agency': '0001',
        'number': '9934120-7',
      },
      {
        'id': 'mock-acc-bradesco',
        'name': 'Conta salário',
        'bank': '237 - Banco Bradesco',
        'type': 0,
        'agency': '1084',
        'number': '33219-4',
      },
    ]);

    book.cards.addAll([
      {
        'id': 'mock-card-nubank',
        'name': 'Nubank Violeta',
        'bank': '260 - Nu Pagamentos',
        'holder': 'CHARLES S SANTOS',
        'brand': 'Mastercard',
        'limit': 1250000,
        'last': '4821',
        'expiry': '08/29',
        'closing': 5,
        'due': 12,
      },
      {
        'id': 'mock-card-itau',
        'name': 'Visa Infinite',
        'bank': '341 - Itaú Unibanco',
        'holder': 'CHARLES S SANTOS',
        'brand': 'Visa',
        'limit': 2400000,
        'last': '9034',
        'expiry': '11/30',
        'closing': 15,
        'due': 22,
      },
      {
        'id': 'mock-card-elo',
        'name': 'Elo Nanquim',
        'bank': '237 - Banco Bradesco',
        'holder': 'CHARLES S SANTOS',
        'brand': 'Elo',
        'limit': 980000,
        'last': '7712',
        'expiry': '04/28',
        'closing': 20,
        'due': 28,
      },
    ]);

    // Em atraso (com lembrete e pagamento parcial para validar selos e alertas).
    book.create(
      Bill(
        'Internet fibra',
        12990,
        addDays(today, -3),
        currency: currency,
        category: 'Internet',
        method: 'Débito automático',
        account: 'Conta principal',
        reminder: 540,
      ),
      sourceId: 'mock-internet',
      frequency: Frequency.monthly,
    );

    book.create(
      Bill(
        'Condomínio',
        68000,
        addDays(today, -5),
        currency: currency,
        category: 'Condomínio',
        method: 'Boleto bancário',
        account: 'Conta principal',
        reminder: 540,
      ),
      sourceId: 'mock-condominio',
      frequency: Frequency.monthly,
    );
    final condo = book.series.last.at(0)!;
    book.pay(condo, 25000, addDays(today, -2));

    // Próximos lançamentos (despesas e receitas).
    book.create(
      Bill(
        'Aluguel',
        240000,
        addDays(today, 2),
        currency: currency,
        category: 'Aluguel',
        method: 'Pix',
        account: 'Conta principal',
        reminder: 540,
      ),
      sourceId: 'mock-aluguel',
      frequency: Frequency.monthly,
    );

    book.create(
      Bill(
        'Energia elétrica',
        24580,
        addDays(today, 4),
        currency: currency,
        category: 'Energia elétrica',
        method: 'Boleto bancário',
        account: 'Conta principal',
      ),
      sourceId: 'mock-energia',
      frequency: Frequency.monthly,
    );

    book.create(
      Bill(
        'Água e esgoto',
        8940,
        addDays(today, 6),
        currency: currency,
        category: 'Água',
        method: 'Débito automático',
        account: 'Conta principal',
      ),
      sourceId: 'mock-agua',
      frequency: Frequency.monthly,
    );

    book.create(
      Bill(
        'Notebook trabalho',
        600000,
        addDays(today, 1),
        currency: currency,
        category: 'Eletrônicos',
        method: 'Cartão de crédito',
        card: 'Visa Infinite',
        reminder: 600,
      ),
      sourceId: 'mock-notebook',
      frequency: Frequency.installment,
      parts: 6,
    );

    book.create(
      Bill(
        'Supermercado',
        115000,
        addDays(today, 5),
        currency: currency,
        category: 'Supermercado',
        method: 'Cartão de crédito',
        card: 'Nubank Violeta',
      ),
      sourceId: 'mock-mercado',
      frequency: Frequency.monthly,
    );

    book.create(
      Bill(
        'Academia',
        13990,
        addDays(today, 8),
        currency: currency,
        category: 'Academia',
        method: 'Cartão de crédito',
        card: 'Elo Nanquim',
      ),
      sourceId: 'mock-academia',
      frequency: Frequency.monthly,
    );

    book.create(
      Bill(
        'Streaming',
        5590,
        addDays(today, 10),
        currency: currency,
        category: 'Streaming',
        method: 'Cartão de crédito',
        card: 'Nubank Violeta',
      ),
      sourceId: 'mock-streaming',
      frequency: Frequency.monthly,
    );

    book.create(
      Bill(
        'Salário',
        850000,
        addDays(today, 3),
        income: true,
        currency: currency,
        category: 'Salário',
        method: 'Transferência bancária',
        account: 'Conta salário',
        reminder: 540,
      ),
      sourceId: 'mock-salario',
      frequency: Frequency.monthly,
    );

    book.create(
      Bill(
        'Freelance app',
        220000,
        addDays(today, 7),
        income: true,
        currency: currency,
        category: 'Freelance',
        method: 'Pix',
        account: 'Reserva diária',
      ),
      sourceId: 'mock-freelance',
      frequency: Frequency.once,
    );

    book.create(
      Bill(
        'Dividendos',
        34000,
        addDays(today, 11),
        income: true,
        currency: currency,
        category: 'Dividendos',
        method: 'Transferência bancária',
        account: 'Reserva diária',
      ),
      sourceId: 'mock-dividendos',
      frequency: Frequency.monthly,
    );

    // Concluídos no mês atual para preencher filtros, resumo e barras de categoria.
    for (final (id, name, amount, offset, category, income) in [
      ('mock-saude', 'Plano de saúde', 59000, -10, 'Plano de saúde', false),
      ('mock-farmacia', 'Farmácia', 11230, -8, 'Farmácia', false),
      ('mock-combustivel', 'Combustível', 26000, -6, 'Combustível', false),
      ('mock-restaurante', 'Restaurante', 18500, -4, 'Restaurante', false),
      ('mock-padaria', 'Padaria', 4850, -1, 'Padaria', false),
      ('mock-cashback', 'Cashback cartão', 9540, -7, 'Cashback', true),
    ]) {
      book.create(
        Bill(
          name,
          amount,
          addDays(today, offset),
          income: income,
          currency: currency,
          category: category,
          method: income ? 'Cashback' : 'Pix',
          account: 'Conta principal',
        ),
        sourceId: id,
        settled: true,
        today: addDays(today, offset),
      );
    }
  });

  if (carts.carts.isEmpty) {
    final feira = Cart(
      'Feira da semana',
      id: 'mock-cart-feira',
      userId: carts.userId,
      budget: 35000,
      items: [
        CartLine('Arroz 5kg', 1, 2990),
        CartLine('Feijão Carioca', 2, 890),
        CartLine('Café Torrado', 1, 2150),
        CartLine('Leite Integral', 6, 549),
        CartLine('Azeite Extra Virgem', 1, 4490),
        CartLine('Peito de Frango', 1, 2890, weight: true, unit: 'kg'),
        CartLine('Maçã Gala', 1, 1390, weight: true, unit: 'kg'),
        CartLine('Banana Prata', 1, 890, weight: true, unit: 'kg'),
      ],
    );

    final farmacia = Cart(
      'Farmácia & Higiene',
      id: 'mock-cart-farmacia',
      userId: carts.userId,
      budget: 15000,
      items: [
        CartLine('Protetor Solar FPS 60', 1, 8990),
        CartLine('Vitamina D', 1, 6490),
        CartLine('Sabonete Líquido', 2, 2290),
      ],
    );

    await carts.save(feira);
    await carts.save(farmacia);
  }

  final repo = FinancingSimulationRepository(store.box, currency);
  if (repo.recent(0).isEmpty) {
    await repo.saveComparison(0, {
      Input.total: '12000',
      Input.count: '3',
      Input.offer: '9990',
    });
  }
  if (repo.recent(1).isEmpty) {
    final inputs = {
      Input.principal: '4500000',
      Input.payment: '129000',
      Input.count: '48',
    };
    final result = simulate({
      Input.principal: 4500000,
      Input.payment: 129000,
      Input.count: 48,
    });
    if (result != null) {
      await repo.save(result, inputs, 'Financiamento carro', false);
    }
  }
  if (repo.recent(2).isEmpty) {
    await repo.saveComparison(2, {
      Input.cash: '220000',
      Input.payment: '24900',
      Input.count: '10',
    });
  }

  await store.box.put(_seedKey, '1');
}
