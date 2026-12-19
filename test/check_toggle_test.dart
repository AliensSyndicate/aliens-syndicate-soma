import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/features/finance/domain/dates.dart';
import 'package:soma/features/finance/domain/ledger.dart';
import 'package:soma/features/finance/presentation/management.dart';

void main() {
  late Store store;
  setUpAll(() => initializeDateFormatting('pt_BR'));
  setUp(() async {
    store = Store(await Hive.openBox<String>('temp', bytes: Uint8List(0)));
  });
  tearDown(() async {
    await Hive.close();
  });

  testWidgets('Check marca em Planejado e desmarca em Concluídos', (t) async {
    final today = day(DateTime.now());
    await store.write((b) => b.create(Bill('Aluguel', 1000, today)));
    await t.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: ListenableBuilder(
              listenable: store,
              builder: (context, _) => Management(
                store,
                today,
                'BRL',
                (_) {},
                (_) {},
                (_) async => false,
                createLabel: S.newEntry,
                onCreate: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    int remaining() => store.book.series.single.at(0)!.remaining;
    expect(remaining(), 1000);
    await t.tap(find.byTooltip(S.conclude));
    await t.pumpAndSettle(const Duration(seconds: 1));
    expect(remaining(), 0);
    await t.tap(find.text(S.concluded));
    await t.pumpAndSettle();
    expect(find.text('Aluguel'), findsOneWidget);
    await t.tap(find.byTooltip(S.undo));
    await t.pumpAndSettle(const Duration(seconds: 1));
    expect(remaining(), 1000);
    expect(find.text('Aluguel'), findsNothing);
    await t.tap(find.text(S.scheduled));
    await t.pumpAndSettle();
    expect(find.text('Aluguel'), findsOneWidget);
    expect(find.byTooltip(S.conclude), findsOneWidget);
  });
}
