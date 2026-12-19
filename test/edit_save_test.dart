import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/features/finance/domain/dates.dart';
import 'package:soma/features/finance/domain/ledger.dart';
import 'package:soma/features/finance/presentation/editor.dart';

void main() {
  late Store store;
  setUpAll(() => initializeDateFormatting('pt_BR'));
  setUp(() async {
    store = Store(await Hive.openBox<String>('temp', bytes: Uint8List(0)));
  });
  tearDown(() async {
    await Hive.close();
  });

  bool enabled(WidgetTester t) =>
      t.widget<SaveButton>(find.byType(SaveButton)).onPressed != null;

  testWidgets('Editar: salvar só habilita com alteração', (t) async {
    await store.write(
      (b) => b.create(Bill('Aluguel', 1000, day(DateTime.now()))),
    );
    final item = store.book.series.single.at(0)!;
    await t.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: Editor(store, item.bill, item: item),
      ),
    );
    await t.pumpAndSettle();
    expect(enabled(t), isFalse);
    await t.enterText(find.byKey(const ValueKey(S.name)), 'Aluguel 2');
    await t.pumpAndSettle();
    expect(enabled(t), isTrue);
    await t.enterText(find.byKey(const ValueKey(S.name)), 'Aluguel');
    await t.pumpAndSettle();
    expect(enabled(t), isFalse);
  });

  testWidgets('Novo lançamento não depende de alteração', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: Editor(store, Bill('Aluguel', 1000, day(DateTime.now()))),
      ),
    );
    await t.pumpAndSettle();
    expect(enabled(t), isTrue);
  });
}
