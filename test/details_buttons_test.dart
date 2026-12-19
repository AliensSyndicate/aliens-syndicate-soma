import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

  Future<void> open(WidgetTester t, Occurrence item, bool registry) async {
    await t.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: Builder(
          builder: (c) => Scaffold(
            body: TextButton(
              onPressed: () => details(c, store, item, registry: registry),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('abrir'));
    await t.pumpAndSettle();
  }

  testWidgets('detalhes: concluir, editar e excluir; depois desfazer', (
    t,
  ) async {
    await store.write(
      (b) => b.create(Bill('Aluguel', 1000, day(DateTime.now()))),
    );
    await open(t, store.book.series.single.at(0)!, false);
    expect(find.text(S.conclude), findsOneWidget);
    expect(find.text(S.edit), findsOneWidget);
    expect(find.text(S.remove), findsOneWidget);
    final full = t.getSize(find.byType(SaveButton)).width;
    for (final label in [S.edit, S.remove]) {
      final box = find.ancestor(
        of: find.text(label),
        matching: find.byType(DecoratedBox),
      );
      expect(t.getSize(box.first).width, full);
    }
    await t.tap(find.text(S.conclude));
    await t.pumpAndSettle();
    expect(store.book.series.single.at(0)!.remaining, 0);
    await open(t, store.book.series.single.at(0)!, false);
    expect(find.text(S.conclude), findsNothing);
    await t.tap(find.text(S.undo));
    await t.pumpAndSettle();
    expect(store.book.series.single.at(0)!.remaining, 1000);
  });

  testWidgets('detalhes na aba Todos só tem editar e excluir', (t) async {
    await store.write(
      (b) => b.create(Bill('Aluguel', 1000, day(DateTime.now()))),
    );
    await open(t, store.book.series.single.at(0)!, true);
    expect(find.text(S.conclude), findsNothing);
    expect(find.text(S.undo), findsNothing);
    expect(find.text(S.edit), findsOneWidget);
    expect(find.text(S.remove), findsOneWidget);
  });
}
