import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/main.dart';

void main() {
  late Store store;
  setUp(() async {
    store = Store(await Hive.openBox<String>('source', bytes: Uint8List(0)));
    await store.write((l) {
      l.cards.add({'name': 'Nubank'});
      l.accounts.add({'name': 'Conta corrente'});
    });
  });
  tearDown(() async {
    await Hive.close();
  });

  testWidgets('Cartão de crédito e conta bancária aparecem conforme a forma', (
    t,
  ) async {
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.newEntry));
    await t.pumpAndSettle();

    Future<void> choose(String field, String option) async {
      await t.ensureVisible(find.text(field));
      await t.pumpAndSettle();
      await t.tap(find.text(field));
      await t.pumpAndSettle();
      final panel = find.byKey(const ValueKey('sheet'));
      final target = find.descendant(of: panel, matching: find.text(option));
      await t.scrollUntilVisible(
        target,
        120,
        scrollable: find.descendant(
          of: panel,
          matching: find.byType(Scrollable),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(target);
      await t.pumpAndSettle();
    }

    expect(find.text(S.cardField), findsNothing);
    expect(find.text(S.accountField), findsNothing);

    await choose(S.noMethod, 'Cartão de crédito');
    expect(find.text(S.cardField), findsOneWidget);
    expect(find.text(S.accountField), findsNothing);
    await t.tap(find.text('Nubank'));
    await t.pumpAndSettle();

    await choose('Cartão de crédito', 'Pix');
    expect(find.text(S.cardField), findsNothing);
    expect(find.text(S.accountField), findsOneWidget);
    await t.tap(find.text('Conta corrente'));
    await t.pumpAndSettle();

    await choose('Pix', 'Dinheiro');
    expect(find.text(S.cardField), findsNothing);
    expect(find.text(S.accountField), findsNothing);
  });
}
