import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/features/finance/domain/dates.dart';
import 'package:soma/features/finance/domain/ledger.dart';

void main() {
  late Store store;
  setUpAll(() => initializeDateFormatting('pt_BR'));
  setUp(() async {
    store = Store(await Hive.openBox<String>('temp', bytes: Uint8List(0)));
  });
  tearDown(() async {
    await Hive.close();
  });

  testWidgets('Item mostra ícones de tipo e de lembrete, sem texto de tipo', (
    t,
  ) async {
    final due = day(DateTime.now());
    await store.write((b) {
      b.create(Bill('Aluguel', 1000, due, reminder: 540));
      b.create(Bill('Salário', 5000, due, income: true));
    });
    final items = [for (final s in store.book.series) s.at(0)!];
    await t.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: Scaffold(body: Entries('Itens', items, (_) {})),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text(S.expense), findsNothing);
    expect(find.text(S.income), findsNothing);
    expect(find.byType(IconSeal), findsNWidgets(3));
    final labels = [
      for (final w in t.widgetList<IconSeal>(find.byType(IconSeal))) w.label,
    ];
    expect(labels, containsAll([S.expense, S.income, S.reminder]));
    for (final seal in t.widgetList(find.byType(IconSeal)).indexed) {
      final size = t.getSize(find.byType(IconSeal).at(seal.$1));
      expect(size.width, size.height);
    }
  });
}
