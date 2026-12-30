import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/features/finance/domain/dates.dart';
import 'package:soma/features/finance/domain/ledger.dart';
import 'package:soma/features/statement/categories.dart';
import 'package:soma/main.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));
  tearDown(() async => Hive.close());

  testWidgets('Card da home vazia abre um novo lançamento', (t) async {
    final store = Store(
      await Hive.openBox<String>('home_card', bytes: Uint8List(0)),
    );
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    expect(find.byType(PhotoCard), findsOneWidget);
    await t.tap(find.text(S.firstEntry.toUpperCase()));
    await t.pumpAndSettle();
    expect(find.byType(SaveButton), findsOneWidget);
  });

  testWidgets('Home exibe o card Gastos do mês e abre as categorias', (
    t,
  ) async {
    final store = Store(
      await Hive.openBox<String>('home_gastos', bytes: Uint8List(0)),
    );
    await store.write(
      (book) => book.create(
        Bill(
          'Supermercado',
          15000,
          day(DateTime.now()),
          currency: 'BRL',
          category: 'Supermercado',
        ),
        frequency: Frequency.once,
      ),
    );
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    final card = find.byType(CategorySummary);
    expect(card, findsOneWidget);
    await t.ensureVisible(card);
    await t.pumpAndSettle();
    await t.tap(card);
    await t.pumpAndSettle();
    expect(find.byType(ExpensesPage), findsOneWidget);
  });
}
