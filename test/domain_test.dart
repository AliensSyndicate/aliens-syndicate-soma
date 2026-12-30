import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:soma/features/finance/domain/money.dart';
import 'package:soma/features/finance/domain/ledger.dart';
import 'package:soma/features/finance/domain/dates.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/features/calculators/engine.dart';
import 'package:soma/features/shopping/cart.dart';
import 'package:soma/features/home/home.dart';
import 'package:soma/features/auth/account.dart';

void main() {
  final d = DateTime(2028, 1, 31);
  final bill = Bill('Teste', 50000, d);
  test('Centavos e entradas brasileiras', () {
    expect(parseCents('1.234,56'), 123456);
    expect(parseCents('0,01'), 1);
    expect(parseCents('9.90'), 990);
    expect(parseCents('10,123'), isNull);
    expect(parseCents('-30'), isNull);
  });
  test('Parcelas sem perdas de 2 até 120', () {
    for (var n = 2; n <= 120; n++) {
      final parts = splitAmount(1234567, n);
      expect(parts.reduce((a, b) => a + b), 1234567);
      expect(parts.first - parts.last, lessThanOrEqualTo(1));
    }
    expect(splitAmount(100, 3), [34, 33, 33]);
    expect(() => splitAmount(1, 2), throwsArgumentError);
  });
  test('Calendário mantém a âncora e os anos bissextos', () {
    expect(addMonths(d, 1), DateTime(2028, 2, 29));
    expect(addMonths(d, 2), DateTime(2028, 3, 31));
    expect(
      Frequency.yearly.at(DateTime(2028, 2, 29), 1),
      DateTime(2029, 2, 28),
    );
    for (final f
        in Frequency.values.skip(1).where((f) => f != Frequency.custom)) {
      final s = Series(bill, frequency: f);
      final date = f.at(d, 100);
      expect(s.between(date, addDays(date, 1)).single.index, 100);
    }
    final quinzenal = Series(
      bill,
      frequency: Frequency.custom,
      every: 2,
      unit: Frequency.weekly,
    );
    expect(quinzenal.at(1)!.bill.due, addDays(d, 14));
    expect(quinzenal.between(addDays(d, 14), addDays(d, 15)).single.index, 1);
  });
  test('Parciais, moedas e projeção independentes', () {
    final l = Ledger()
      ..create(bill, frequency: Frequency.monthly)
      ..create(Bill('A', 100000, d, income: true), settled: true, today: d)
      ..create(Bill('B', 123, d, currency: 'USD'));
    final s = l.series.first;
    l.pay(s.at(0)!, 20000, d);
    expect(s.at(0)!.remaining, 30000);
    expect(s.at(1)!.paid, 0);
    expect(() => l.pay(s.at(0)!, 30001, d), throwsArgumentError);
    expect(Report(l, d, 'BRL').projected, 50000);
    expect(Report(l, d, 'BRL').realized, 80000);
    expect(Report(l, d, 'USD').projected, -123);
    l.pay(s.at(0)!, 30000, addDays(d, 1));
    expect(Report(l, addDays(d, 1), 'BRL').paid, 30000);
    expect(Ledger.decode(l.encode()).series.first.at(0)!.payments.length, 2);
  });
  test('Exceções, alteração futura e exclusão preservam passado', () {
    final l = Ledger()..create(bill, frequency: Frequency.monthly);
    final s = l.series.first;
    l.pay(s.at(0)!, 50000, d);
    l.change(s.at(1)!, Scope.current, null);
    l.change(s.at(2)!, Scope.future, Bill('Nova', 100, addMonths(d, 2)));
    expect(l.range(d, addMonths(d, 4)).map((o) => o.bill.amount), [
      50000,
      100,
      100,
    ]);
    expect(closestBills(l, addMonths(d, 12), true).length, 3);
    expect(l.range(d, addMonths(d, 1)).single.paid, 50000);
  });
  test('Descontos compostos, custo e amortização', () {
    expect(discount(10000, 1000, 2000), 7200);
    expect(bundle(100, 3, 2), 200);
    expect(unitCost(500, 0.5, 2), 500);
    expect(cost(3, 100), 300);
    expect(() => cost(121, 1), throwsArgumentError);
    for (final sac in [true, false]) {
      final r = finance(
        amount: 10001,
        down: 1,
        charges: 9,
        months: 3,
        rate: 0,
        sac: sac,
      );
      expect(r.total, 10010);
    }
    expect(
      finance(
        amount: 10000,
        down: 0,
        charges: 0,
        months: 2,
        rate: 100,
        sac: true,
      ).total,
      10150,
    );
  });
  test('Carrinho não bloqueia excedente', () {
    final c = Cart('Mercado', budget: 100);
    c.items.add(CartLine('Arroz', 2, 60));
    c.items.add(CartLine('Luz', 1, 10, expense: true));
    expect(c.balance, -30);
    expect(c.expenses, 10);
    expect(Cart.read(c.toJson()).balance, -30);
  });
  test('Alteração remota impede salvar edição antiga', () {
    final a = Ledger()..create(bill);
    final item = a.series.single.at(0)!;
    final b = Ledger.decode(a.encode())..pay(item, 500, d);
    expect(
      () => b.change(item, Scope.current, Bill('Outra', 100, d)),
      throwsStateError,
    );
    expect(b.series.single.at(0)!.remaining, 49500);
  });
  test('Conflitos e idempotência', () {
    expect(compare('a', 'b', 'c'), Direction.conflict);
    expect(compare('a', 'b', 'b'), Direction.none);
    expect(compare('a', 'a', 'c'), Direction.download);
    expect(compare('a', 'b', 'a'), Direction.upload);
    // Reinstalação: base vazia + settings locais vazios baixam da nuvem sem conflito.
    expect(
      compare('', '{"categories":{},"cards":[],"accounts":[]}', 'remoto',
          localEmpty: true),
      Direction.download,
    );
    // Se já houve alteração local antes do login, mantém conflito para proteger dados.
    expect(
      compare('', 'local-alterado', 'remoto'),
      Direction.conflict,
    );
  });
  test('Hive reabre, desfaz e isola perfis', () async {
    final tmp = await Directory.systemTemp.createTemp('soma_test');
    Hive.init(tmp.path);
    try {
      final store = Store(await Hive.openBox<String>('a'));
      await store.write((l) => l.create(bill));
      await store.box.close();
      final reopened = Store(await Hive.openBox<String>('a'));
      final o = reopened.book.series.first.at(0)!;
      final undo = reopened.removalUndo(o);
      await reopened.write((l) => l.change(o, Scope.current, null));
      expect(reopened.book.series, isEmpty);
      await undo();
      expect(reopened.book.series.first.base.amount, 50000);
      expect(Store(await Hive.openBox<String>('b')).book.series, isEmpty);
    } finally {
      await Hive.close();
      await tmp.delete(recursive: true);
    }
  });
  test('Migração do Hive local importa lançamentos e limpa box local', () async {
    final tmp = await Directory.systemTemp.createTemp('soma_migrate');
    Hive.init(tmp.path);
    try {
      final localBox = await Hive.openBox<String>('local');
      final localStore = Store(localBox);
      await localStore.write((l) {
        l.create(bill);
        l.categories['Casa'] = 1;
        l.cards.add({'id': 'c1', 'name': 'Card A'});
        l.accounts.add({'id': 'a1', 'name': 'Conta A'});
      });

      final userStore = Store(await Hive.openBox<String>('uid_test'));
      await userStore.write((l) {
        l.categories['Lazer'] = 2;
        l.cards.add({'id': 'c2', 'name': 'Card B'});
      });

      expect(await importLocalLedger(userStore, localBox), isTrue);
      expect(userStore.book.series.length, 1);
      expect(userStore.book.categories.keys, containsAll(['Casa', 'Lazer']));
      expect(userStore.book.cards.length, 2);
      expect(userStore.book.accounts.length, 1);
      expect(localBox.get('ledger'), isNull);
      // Segunda execução é idempotente e não duplica.
      expect(await importLocalLedger(userStore, localBox), isFalse);
    } finally {
      await Hive.close();
      await tmp.delete(recursive: true);
    }
  });
  test('mergeSettingsJson une configurações locais e remotas sem duplicar', () {
    final merged = mergeSettingsJson(
      '{"categories":{"Casa":1,"Mercado":2},"cards":[{"id":"c1","name":"A"}],"accounts":[]}',
      '{"categories":{"Casa":9,"Lazer":3},"cards":[{"id":"c1","name":"A"},{"id":"c2","name":"B"}],"accounts":[{"id":"a1","name":"Conta"}]}',
    );
    expect(merged, contains('"Casa":9'));
    expect(merged, contains('"Mercado":2'));
    expect(merged, contains('"Lazer":3'));
    expect(merged, contains('"c1"'));
    expect(merged, contains('"c2"'));
    expect(merged, contains('"a1"'));
  });
}
