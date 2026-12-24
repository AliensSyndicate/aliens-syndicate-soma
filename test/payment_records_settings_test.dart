import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/data/card_secret.dart';
import 'package:soma/features/finance/data/catalog.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/main.dart';

void main() {
  late Store store;
  late SecretKey key;

  setUp(() async {
    key = await AesGcm.with256bits().newSecretKey();
    CardSecret.keyLoader = () async => key;
    store = Store(
      await Hive.openBox<String>('settings_records', bytes: Uint8List(0)),
    );
  });

  tearDown(() async {
    await Hive.close();
  });

  Future<void> openSettings(WidgetTester t) async {
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.settings));
    await t.pumpAndSettle();
  }

  Future<void> pickFromCatalog(
    WidgetTester t,
    String fieldKey,
    String query,
    String option,
  ) async {
    final target = find.byKey(ValueKey(fieldKey));
    await t.ensureVisible(target);
    await t.pumpAndSettle();
    await t.tap(target);
    await t.pumpAndSettle();
    await t.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('sheet')),
        matching: find.byType(TextField),
      ),
      query,
    );
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(
      find.descendant(
        of: find.byKey(const ValueKey('sheet')),
        matching: find.text(option),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> typeField(WidgetTester t, String fieldKey, String text) async {
    final target = find.byKey(ValueKey(fieldKey));
    await t.ensureVisible(target);
    await t.pumpAndSettle();
    await t.enterText(target, text);
    await t.pumpAndSettle();
  }

  testWidgets('Configurações permite adicionar, listar, editar e excluir contas bancárias', (
    t,
  ) async {
    store.afterSave = () {};
    await t.runAsync(() => loadCatalog(institutionsAsset));
    await openSettings(t);

    expect(find.text(S.records), findsOneWidget);
    await t.ensureVisible(find.text(S.bankAccount));
    await t.tap(find.text(S.bankAccount));
    await t.pumpAndSettle();

    expect(find.text(S.noAccount), findsOneWidget);

    await t.tap(find.text(S.create.toUpperCase()));
    await t.pumpAndSettle();

    await typeField(t, S.accountNickname, 'Conta Principal');
    await pickFromCatalog(t, S.bank, 'itau unibanco', '341 - Itaú Unibanco');
    await typeField(t, S.agency, '1234');
    await typeField(t, S.accountNumber, '56789-0');
    await t.tap(find.text(S.save));
    await t.pumpAndSettle();

    expect(store.book.accounts, hasLength(1));
    final originalId = store.book.accounts.single['id'] as String;
    expect(find.text('Conta Principal'), findsOneWidget);
    expect(find.byTooltip(S.edit), findsNothing);
    expect(find.byTooltip(S.remove), findsNothing);
    expect(
      find.text('341 - Itaú Unibanco • ${S.checking} • ${S.agency} 1234'),
      findsOneWidget,
    );

    await t.tap(find.text('Conta Principal'));
    await t.pumpAndSettle();
    expect(find.widgetWithText(CloseHeader, S.editAccount), findsOneWidget);
    expect(find.byTooltip(S.copy), findsWidgets);

    await typeField(t, S.accountNickname, 'Reserva');
    await t.ensureVisible(find.text(S.savings));
    await t.pumpAndSettle();
    await t.tap(find.text(S.savings));
    await t.pumpAndSettle();
    await typeField(t, S.agency, '4321');
    await t.tap(find.text(S.save));
    await t.pumpAndSettle();

    expect(store.book.accounts, hasLength(1));
    expect(store.book.accounts.single['id'], originalId);
    expect(store.book.accounts.single['name'], 'Reserva');
    expect(store.book.accounts.single['type'], 1);
    expect(find.text('Reserva'), findsOneWidget);
    expect(
      find.text('341 - Itaú Unibanco • ${S.savings} • ${S.agency} 4321'),
      findsOneWidget,
    );

    await t.tap(find.text('Reserva'));
    await t.pumpAndSettle();
    await t.tap(find.text(S.remove));
    await t.pumpAndSettle();
    await t.tap(find.text(S.cancel));
    await t.pumpAndSettle();
    expect(store.book.accounts, hasLength(1));

    await t.tap(find.text(S.remove));
    await t.pumpAndSettle();
    await t.tap(find.text(S.confirm));
    await t.pumpAndSettle();

    expect(store.book.accounts, isEmpty);
    expect(find.text(S.noAccount), findsOneWidget);
    expect(store.box.get('clearRecords'), '["accounts/$originalId"]');
  });

  testWidgets('Configurações permite adicionar, listar, editar e excluir cartões de crédito', (
    t,
  ) async {
    store.afterSave = () {};
    await t.runAsync(() async {
      await loadCatalog(institutionsAsset);
      await loadCatalog(brandsAsset);
    });
    await openSettings(t);

    await t.ensureVisible(find.text(S.creditCards));
    await t.tap(find.text(S.creditCards));
    await t.pumpAndSettle();

    expect(find.text(S.noCard), findsOneWidget);

    await t.tap(find.text(S.create.toUpperCase()));
    await t.pumpAndSettle();

    await typeField(t, S.nickname, 'Visa Ouro');
    await typeField(t, S.cardNumber, '4111111111111111');
    await typeField(t, S.holderName, 'MARIA S SILVA');
    await pickFromCatalog(t, S.bank, 'itau unibanco', '341 - Itaú Unibanco');
    await pickFromCatalog(t, S.brand, 'visa', 'Visa');
    await typeField(t, S.limit, '5000,00');
    await typeField(t, S.expiry, '1230');
    await typeField(t, S.cvv, '987');
    await typeField(t, S.closing, '05');
    await typeField(t, S.due, '12');
    await t.tap(find.text(S.save));
    await t.pumpAndSettle();

    expect(store.book.cards, hasLength(1));
    final originalId = store.book.cards.single['id'] as String;
    expect(store.book.cards.single['cvvEnc'], isNotNull);
    expect(find.text('Visa Ouro'), findsOneWidget);
    expect(find.byTooltip(S.edit), findsNothing);
    expect(find.byTooltip(S.remove), findsNothing);
    expect(find.text('Visa • 341 - Itaú Unibanco • •••• 1111'), findsOneWidget);

    await t.tap(find.text('Visa Ouro'));
    await t.pumpAndSettle();
    expect(find.widgetWithText(CloseHeader, S.editCard), findsOneWidget);
    expect(find.text('4111 1111 1111 1111'), findsOneWidget);
    expect(find.text('987'), findsOneWidget);
    expect(find.byTooltip(S.copy), findsWidgets);

    await typeField(t, S.nickname, 'Visa Platinum');
    await typeField(t, S.due, '15');
    await t.tap(find.text(S.save));
    await t.pumpAndSettle();

    expect(store.book.cards, hasLength(1));
    expect(store.book.cards.single['id'], originalId);
    expect(store.book.cards.single['name'], 'Visa Platinum');
    expect(store.book.cards.single['due'], 15);
    expect(find.text('Visa Platinum'), findsOneWidget);

    await t.tap(find.text('Visa Platinum'));
    await t.pumpAndSettle();
    await t.tap(find.text(S.remove));
    await t.pumpAndSettle();
    await t.tap(find.text(S.confirm));
    await t.pumpAndSettle();

    expect(store.book.cards, isEmpty);
    expect(find.text(S.noCard), findsOneWidget);
    expect(store.box.get('clearRecords'), '["creditCards/$originalId"]');
  });

  testWidgets('Editar cartão sem decifrar número mantém os dados cifrados originais', (
    t,
  ) async {
    await store.write(
      (book) => book.cards.add({
        'id': 'card-remote',
        'name': 'Cartão Remoto',
        'numberEnc': 'invalid-cipher-from-another-device',
        'holder': 'JOAO SILVA',
        'bank': '341 - Itaú Unibanco',
        'brand': 'Visa',
        'limit': 200000,
        'expiry': '10/29',
        'last': '9999',
        'closing': 3,
        'due': 10,
      }),
    );

    await openSettings(t);
    await t.ensureVisible(find.text(S.creditCards));
    await t.tap(find.text(S.creditCards));
    await t.pumpAndSettle();

    await t.tap(find.text('Cartão Remoto'));
    await t.pumpAndSettle();

    await typeField(t, S.nickname, 'Cartão Atualizado');
    await t.tap(find.text(S.save));
    await t.pumpAndSettle();

    final card = store.book.cards.single;
    expect(card['id'], 'card-remote');
    expect(card['name'], 'Cartão Atualizado');
    expect(card['numberEnc'], 'invalid-cipher-from-another-device');
    expect(card['last'], '9999');
  });
}
