import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:soma/features/finance/domain/dates.dart';
import 'package:soma/features/finance/domain/ledger.dart';
import 'package:soma/features/notifications/reminders.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import 'support/fake_plugin.dart';

void main() {
  setUpAll(() async {
    tzdata.initializeTimeZones();
    await initializeDateFormatting('pt_BR');
  });
  // Lembrete no mesmo jeito que o editor grava: 9h, com 1 dia de antecedência.
  const nineAmDayBefore = 9 * 60 - 1440;

  Future<(FakePlugin, DateTime)> run(
    Ledger Function(DateTime due) build,
  ) async {
    final plugin = FakePlugin();
    final due = addDays(day(DateTime.now()), 3);
    await Reminders(plugin: plugin).schedule(build(due));
    return (plugin, due);
  }

  test('agenda o lembrete no dia anterior, às 9h', () async {
    final (plugin, due) = await run(
      (due) =>
          Ledger()
            ..create(Bill('Aluguel', 100000, due, reminder: nineAmDayBefore)),
    );
    final item = plugin.scheduled.single;
    expect(item.at, DateTime(due.year, due.month, due.day - 1, 9));
    expect(item.payload, endsWith('/0'));
  });

  test('o texto diz qual é o lançamento, o valor e a data', () async {
    final (plugin, due) = await run(
      (due) =>
          Ledger()
            ..create(Bill('Aluguel', 340000, due, reminder: nineAmDayBefore)),
    );
    final item = plugin.scheduled.single;
    expect(item.title, 'Um lembrete para você!');
    expect(item.body, contains('Aluguel'));
    expect(item.body, contains('3.400,00'));
    expect(item.body, contains('amanhã'));
    expect(item.body, contains(DateFormat('dd/MM', 'pt_BR').format(due)));
  });

  test('só existe o botão de marcar como pago', () async {
    final (plugin, _) = await run(
      (due) =>
          Ledger()
            ..create(Bill('Salário', 1128300, due, reminder: nineAmDayBefore)),
    );
    final actions = plugin.scheduled.single.actions;
    expect(actions, hasLength(1));
    expect(actions.single.id, 'settle');
    expect(actions.single.title, 'Marcar como pago');
    expect(actions.single.showsUserInterface, isFalse);
  });

  test('não agenda lançamento já concluído', () async {
    final (plugin, _) = await run((due) {
      final book = Ledger()
        ..create(Bill('Aluguel', 1000, due, reminder: nineAmDayBefore));
      book.pay(book.series.single.at(0)!, 1000, DateTime.now());
      return book;
    });
    expect(plugin.scheduled, isEmpty);
  });

  test('ignora lembrete no passado', () async {
    final plugin = FakePlugin();
    final due = addDays(day(DateTime.now()), -5);
    final book = Ledger()
      ..create(Bill('Antigo', 1000, due, reminder: nineAmDayBefore));
    await Reminders(plugin: plugin).schedule(book);
    expect(plugin.scheduled, isEmpty);
  });
}
