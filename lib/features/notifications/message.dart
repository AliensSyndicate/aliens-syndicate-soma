import 'package:intl/intl.dart';

import '../../design/tokens/strings.dart';
import '../finance/domain/ledger.dart';
import '../finance/domain/dates.dart';
import '../finance/domain/money.dart';

class ReminderMessage {
  final String title, body, action;
  const ReminderMessage(this.title, this.body, this.action);
}

// Texto da notificação conforme a distância entre o disparo e o vencimento.
ReminderMessage reminderMessage(Occurrence item, DateTime at) {
  final b = item.bill;
  final days = DateTime.utc(
    b.due.year,
    b.due.month,
    b.due.day,
  ).difference(DateTime.utc(at.year, at.month, at.day)).inDays;
  final date = DateFormat('dd/MM', 'pt_BR').format(b.due);
  final amount = money(item.remaining, b.currency);
  if (b.income) {
    final when = days <= 0
        ? 'hoje, dia $date'
        : days == 1
        ? 'amanhã, dia $date'
        : 'o dia $date';
    return ReminderMessage(
      S.reminderTitle,
      'Uma boa notícia! Você tem um recebimento de $amount referente a '
      '${b.name} previsto para $when.',
      S.markReceived,
    );
  }
  final when = days <= 0
      ? 'hoje'
      : days == 1
      ? 'amanhã'
      : 'em $days dias';
  final body = item.series.frequency == Frequency.once
      ? 'Sua conta de ${b.name}, no valor de $amount, vence $when, dia $date. '
            '${days <= 0 ? 'Não se esqueça de realizar o pagamento.' : 'Mantenha suas finanças em dia e evite juros desnecessários.'}'
      : 'Passando para lembrar que sua conta recorrente de ${b.name}, '
            'no valor de $amount, vence $when, dia $date.';
  return ReminderMessage(S.reminderTitle, body, S.markPaid);
}
