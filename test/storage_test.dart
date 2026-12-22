import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/auth/account.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/features/finance/domain/ledger.dart';
import 'package:soma/features/settings/storage.dart';
import 'package:soma/features/shopping/cart.dart';
import 'package:soma/main.dart';

void main() {
  late Store store;
  late CartStore carts;
  setUp(() async {
    store = Store(await Hive.openBox<String>('storage', bytes: Uint8List(0)));
    carts = CartStore(await Hive.openBox<String>('carts', bytes: Uint8List(0)));
    await carts.save(
      Cart('Feira'),
      product: CartLine('Uva', 1, 500, barcode: '123'),
    );
    await store.box.putAll({
      'simulation/BRL/1': '{}',
      'simulation/USD/2': '{}',
      'currency': 'USD',
      'profile': 'ok',
    });
    final date = DateTime(2030, 1, 1);
    await store.write((b) {
      b.series.add(
        Series(
          Bill('Luz', 500, date, reminder: 90),
          exceptions: {0: Bill('Luz', 700, date, reminder: 30)},
          history: {
            0: [Payment(100, date)],
          },
        ),
      );
      b.cards.add({'id': 'c'});
      b.accounts.add({'id': 'a'});
      b.categories['Teste'] = 1;
    });
  });
  tearDown(() => Hive.close());
  test(
    'Calendário limpa lembretes e mantém vencimentos e pagamentos',
    () async {
      await clearStorage(store, carts, {StorageArea.calendar});
      final series = Store(store.box).book.series.single;
      expect(series.base.reminder, isNull);
      expect(series.at(0)!.bill.reminder, isNull);
      expect(series.at(0)!.remaining, 600);
      expect(series.at(0)!.bill.due, DateTime(2030, 1, 1));
      expect(carts.carts, isNotEmpty);
    },
  );
  test('Limpeza parcial isola carrinhos, calculadoras e lançamentos', () async {
    await clearStorage(store, carts, {StorageArea.calculators});
    expect(
      store.box.keys.where((key) => key.toString().startsWith('simulation/')),
      isEmpty,
    );
    expect(carts.lookup('123'), isNotNull);
    await clearStorage(store, carts, {StorageArea.carts});
    expect(carts.carts, isEmpty);
    expect(carts.lookup('123'), isNull);
    expect(carts.box!.isEmpty, isTrue);
    expect(store.book.series.single.base.reminder, 90);
    await clearStorage(store, carts, {StorageArea.entries});
    expect(store.book.series, isEmpty);
    expect(store.book.cards, isNotEmpty);
    expect(store.book.accounts, isNotEmpty);
    expect(store.book.categories, isNotEmpty);
  });
  test('Cadastros enfileiram apenas os registros da conta atual', () async {
    store.afterSave = () {};
    await clearStorage(store, carts, {StorageArea.records});
    expect(store.box.get('clearRecords'), '["creditCards/c","accounts/a"]');
    expect(store.book.series, isNotEmpty);
  });
  testWidgets(
    'Apagar tudo permite cancelar e preserva perfil e moeda ao confirmar',
    (t) async {
      await t.pumpWidget(
        SomaApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: StorageSelection(store, carts, synced: false),
            ),
          ),
        ),
      );
      Future<void> tap(String name) async {
        final target = find.text(name);
        await t.ensureVisible(target);
        await t.tap(target);
        await t.pumpAndSettle();
      }

      expect(
        find.byType(RowCard),
        findsNWidgets(StorageArea.values.length + 1),
      );
      final circles = find.byType(SelectionCircle);
      await t.tap(circles.at(1));
      await t.pumpAndSettle();
      expect(t.widget<SelectionCircle>(circles.at(1)).selected, isTrue);
      expect(t.widget<SelectionCircle>(circles.first).selected, isFalse);
      await tap('Selecionar tudo');
      await tap('Apagar tudo');
      await tap(S.cancel);
      expect(store.book.series, isNotEmpty);
      expect(carts.carts, isNotEmpty);
      await tap('Apagar tudo');
      await tap(S.confirm);
      expect(Store(store.box).book.encode(), Ledger().encode());
      expect(carts.carts, isEmpty);
      expect(store.box.get('currency'), 'USD');
      expect(store.box.get('profile'), 'ok');
      expect(store.box.containsKey('simulation/USD/2'), isFalse);
    },
  );
  testWidgets('Convite na Home abre cadastro e Conta explica o modo local', (
    t,
  ) async {
    await t.pumpWidget(Soma(store, account: Account()));
    await t.pumpAndSettle();
    expect(find.text(S.cloudTitle), findsOneWidget);
    await t.tap(find.text(S.createAccount));
    await t.pumpAndSettle();
    expect(find.text('Confirmar senha'), findsOneWidget);
    await t.tap(find.byTooltip(S.close));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.settings));
    await t.pumpAndSettle();
    expect(find.text(S.authHint), findsOneWidget);
    await t.ensureVisible(find.text('Apagar dados'));
    await t.pumpAndSettle();
    await t.tap(find.text('Apagar dados'));
    await t.pumpAndSettle();
    expect(find.text('Selecionar tudo'), findsOneWidget);
  });
}
