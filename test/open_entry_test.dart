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

  Future<void> pump(
    WidgetTester t, {
    Frequency frequency = Frequency.once,
    int filter = 0,
  }) async {
    final today = day(DateTime.now());
    await store.write(
      (b) => b.create(Bill('Aluguel', 1000, today), frequency: frequency),
    );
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
                (o) => openEntry(context, store, o),
                (_) async => false,
                filter: filter,
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('Tocar no item abre direto a edição, sem modal', (t) async {
    await pump(t);
    await t.tap(find.text('Aluguel'));
    await t.pumpAndSettle();
    expect(find.byType(Editor), findsOneWidget);
    expect(find.byKey(const ValueKey('sheet')), findsNothing);
    expect(find.text(S.conclude), findsNothing);
    expect(find.text(S.changeScope), findsNothing);
  });

  testWidgets('Alcance da edição só é perguntado ao salvar', (t) async {
    await pump(t, frequency: Frequency.monthly);
    await t.tap(find.text('Aluguel').first);
    await t.pumpAndSettle();
    expect(find.text(S.changeScope), findsNothing);
    await t.enterText(find.byKey(const ValueKey(S.name)), 'Aluguel 2');
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, S.edit));
    await t.pumpAndSettle();
    expect(find.text(S.changeScope), findsOneWidget);
    await t.tap(find.text(S.scope[Scope.current.index]));
    await t.pumpAndSettle();
    expect(find.byType(Editor), findsNothing);
    expect(store.book.series.single.at(0)!.bill.name, 'Aluguel 2');
  });

  testWidgets('Excluir pela edição remove e permite desfazer', (t) async {
    await pump(t);
    await t.tap(find.text('Aluguel'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text(S.remove));
    await t.tap(find.text(S.remove));
    await t.pumpAndSettle();
    await t.tap(find.text(S.confirm));
    await t.pumpAndSettle();
    expect(store.book.series, isEmpty);
    expect(find.byType(Editor), findsNothing);
    await t.tap(find.text(S.undo));
    await t.pumpAndSettle();
    expect(store.book.series, hasLength(1));
  });

  testWidgets('Cadastros mostram o nome editado sem sair da tela', (t) async {
    await pump(t, frequency: Frequency.monthly, filter: 2);
    await t.tap(find.text('Aluguel'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey(S.name)), 'Aluguel 2');
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, S.edit));
    await t.pumpAndSettle();
    await t.tap(find.text(S.scope[Scope.current.index]));
    await t.pumpAndSettle();
    expect(find.text('Aluguel 2'), findsOneWidget);
  });
}
