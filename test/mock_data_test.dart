import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:soma/app/mock_data.dart';
import 'package:soma/features/calculators/simulations.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/features/shopping/cart.dart';

void main() {
  test('seedMockData preenche todas as áreas e não duplica ao repetir', () async {
    final store = Store(await Hive.openBox<String>('mock_s', bytes: Uint8List(0)));
    final carts = CartStore(
      await Hive.openBox<String>('mock_c', bytes: Uint8List(0)),
    );
    addTearDown(Hive.close);

    await seedMockData(store, carts);
    final firstSeriesCount = store.book.series.length;
    final firstCardsCount = store.book.cards.length;
    final firstAccountsCount = store.book.accounts.length;
    final firstCartsCount = carts.carts.length;

    expect(firstSeriesCount, greaterThanOrEqualTo(15));
    expect(firstCardsCount, 3);
    expect(firstAccountsCount, 3);
    expect(firstCartsCount, 2);

    final repo = FinancingSimulationRepository(store.box, 'BRL');
    expect(repo.recent(0), isNotEmpty);
    expect(repo.recent(1), isNotEmpty);
    expect(repo.recent(2), isNotEmpty);

    // Segunda execução não deve duplicar nenhum registro.
    await seedMockData(store, carts);
    expect(store.book.series.length, firstSeriesCount);
    expect(store.book.cards.length, firstCardsCount);
    expect(store.book.accounts.length, firstAccountsCount);
    expect(carts.carts.length, firstCartsCount);
  });
}
