import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cryptography/cryptography.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/data/card_secret.dart';
import 'package:soma/features/finance/data/catalog.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/main.dart';

void main() {
  late Store store;
  setUp(() async {
    CardSecret.keyLoader = () => AesGcm.with256bits().newSecretKey();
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
    await t.tap(find.byTooltip(S.accounts));
    await t.pumpAndSettle();
    await t.tap(find.text(S.create.toUpperCase()));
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
        // O campo de busca também tem rolagem própria; vale a da lista.
        scrollable: find.descendant(
          of: find.descendant(
            of: panel,
            matching: find.byType(SingleChildScrollView),
          ),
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
    await choose(S.cardField, 'Nubank');
    expect(find.text('Nubank'), findsOneWidget);

    await choose('Cartão de crédito', 'Pix');
    expect(find.text(S.cardField), findsNothing);
    expect(find.text(S.accountField), findsOneWidget);
    await choose(S.accountField, 'Conta corrente');
    expect(find.text('Conta corrente'), findsOneWidget);

    await choose('Pix', 'Dinheiro');
    expect(find.text(S.cardField), findsNothing);
    expect(find.text(S.accountField), findsNothing);
  });

  testWidgets('Novo cartão a partir do lançamento é cadastrado e selecionado', (
    t,
  ) async {
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.accounts));
    await t.pumpAndSettle();
    await t.tap(find.text(S.create.toUpperCase()));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text(S.noMethod));
    await t.pumpAndSettle();
    await t.tap(find.text(S.noMethod));
    await t.pumpAndSettle();
    await t.tap(
      find.descendant(
        of: find.byKey(const ValueKey('sheet')),
        matching: find.text('Cartão de crédito'),
      ),
    );
    await t.pumpAndSettle();
    await t.ensureVisible(find.text(S.cardField));
    await t.pumpAndSettle();
    await t.tap(find.text(S.cardField));
    await t.pumpAndSettle();
    await t.tap(
      find.descendant(
        of: find.byKey(const ValueKey('sheet')),
        matching: find.text(S.create.toUpperCase()),
      ),
    );
    await t.pumpAndSettle();

    Future<void> type(String key, String text) async {
      await t.enterText(find.byKey(ValueKey(key)), text);
      await t.pumpAndSettle();
    }

    expect(find.byTooltip(S.settings), findsOneWidget);
    await type(S.nickname, 'Visa Ouro');
    await type(S.cardNumber, '4111111111111111');
    await type(S.holderName, 'MARIA S SILVA');
    await t.runAsync(() async {
      await loadCatalog(institutionsAsset);
      await loadCatalog(brandsAsset);
    });
    await t.ensureVisible(find.byKey(ValueKey(S.bank)));
    await t.pumpAndSettle();
    await t.tap(find.byKey(ValueKey(S.bank)));
    await t.pumpAndSettle();
    await t.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('sheet')),
        matching: find.byType(TextField),
      ),
      'itau unibanco',
    );
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('341 - Itaú Unibanco'));
    await t.pumpAndSettle();
    expect(find.text('341 - Itaú Unibanco'), findsOneWidget);
    await t.ensureVisible(find.byKey(ValueKey(S.brand)));
    await t.pumpAndSettle();
    await t.tap(find.byKey(ValueKey(S.brand)));
    await t.pumpAndSettle();
    await t.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('sheet')),
        matching: find.byType(TextField),
      ),
      'visa',
    );
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(
      find.descendant(
        of: find.byKey(const ValueKey('sheet')),
        matching: find.text('Visa'),
      ),
    );
    await t.pumpAndSettle();
    await type(S.limit, '5000,00');
    await type(S.expiry, '1230');
    await type(S.cvv, '123');
    await type(S.closing, '05');
    await type(S.due, '12');
    await t.ensureVisible(find.text(S.save));
    await t.pumpAndSettle();
    await t.tap(find.text(S.save));
    await t.pumpAndSettle();

    expect(store.book.cards.any((c) => c['name'] == 'Visa Ouro'), isTrue);
    expect(find.text('Visa Ouro'), findsWidgets);
    expect(find.byTooltip(S.close), findsOneWidget);
  });
}
