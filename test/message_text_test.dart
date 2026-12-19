import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:soma/features/finance/domain/dates.dart';
import 'package:soma/features/finance/domain/ledger.dart';
import 'package:soma/features/notifications/message.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  Occurrence item(Bill bill, {Frequency frequency = Frequency.once}) {
    final book = Ledger()..create(bill, frequency: frequency);
    return book.series.single.at(0)!;
  }

  final due = DateTime(2026, 12, 20);
  String text(ReminderMessage m) => m.body.replaceAll('\u00a0', ' ');
  DateTime before(int days) => DateTime(2026, 12, 20 - days, 9);

  test('conta que vence amanhã', () {
    final m = reminderMessage(item(Bill('Internet', 12990, due)), before(1));
    expect(m.title, 'Um lembrete para você!');
    expect(
      text(m),
      'Sua conta de Internet, no valor de R\$ 129,90, vence amanhã, dia 20/12. '
      'Mantenha suas finanças em dia e evite juros desnecessários.',
    );
    expect(m.action, 'Marcar como pago');
  });

  test('conta que vence hoje', () {
    final m = reminderMessage(item(Bill('Internet', 12990, due)), before(0));
    expect(
      text(m),
      'Sua conta de Internet, no valor de R\$ 129,90, vence hoje, dia 20/12. '
      'Não se esqueça de realizar o pagamento.',
    );
  });

  test('conta que vence em alguns dias', () {
    final m = reminderMessage(item(Bill('Internet', 12990, due)), before(3));
    expect(text(m), contains('vence em 3 dias, dia 20/12'));
  });

  test('recebimento previsto', () {
    final m = reminderMessage(
      item(Bill('Salário', 500000, due, income: true)),
      before(1),
    );
    expect(
      text(m),
      'Uma boa notícia! Você tem um recebimento de R\$ 5.000,00 referente a '
      'Salário previsto para amanhã, dia 20/12.',
    );
    expect(m.action, 'Marcar como recebido');
  });

  test('pagamento recorrente', () {
    final m = reminderMessage(
      item(Bill('Netflix', 5990, due), frequency: Frequency.monthly),
      before(1),
    );
    expect(
      text(m),
      'Passando para lembrar que sua conta recorrente de Netflix, '
      'no valor de R\$ 59,90, vence amanhã, dia 20/12.',
    );
  });
}
