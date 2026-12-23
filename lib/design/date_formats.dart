import 'package:intl/intl.dart';

import '../features/finance/domain/dates.dart';
import '../features/finance/domain/ledger.dart';
import 'tokens/tokens.dart';

/// Descreve a repetição do cadastro, como "Todo dia 4" ou "Toda quinta-feira".
String recurrenceText(Series s) {
  final d = s.base.due;
  final dayNumber = 'dia ${d.day}';
  final weekday = DateFormat('EEEE', 'pt_BR').format(d);
  final every = d.weekday >= 6 ? 'Todo' : 'Toda';
  String unitText(Frequency u) => switch (u) {
    Frequency.daily => S.unitDay,
    Frequency.weekly => S.unitWeek,
    Frequency.monthly => S.unitMonth,
    _ => S.unitYear,
  }.toLowerCase();
  return switch (s.frequency) {
    Frequency.once => DateFormat("d 'de' MMMM 'de' y", 'pt_BR').format(d),
    Frequency.daily => 'Todo dia',
    Frequency.weekdays => 'Dias úteis',
    Frequency.weekends => 'Fins de semana',
    Frequency.weekly => '$every $weekday',
    Frequency.monthly => 'Todo $dayNumber',
    Frequency.quarterly => 'A cada 3 meses, $dayNumber',
    Frequency.yearly =>
      "Todo $dayNumber de ${DateFormat('MMMM', 'pt_BR').format(d)}",
    Frequency.installment => 'Parcelado em ${s.end}x, todo $dayNumber',
    Frequency.custom => 'A cada ${s.every} ${unitText(s.unit)}',
  };
}

String shortDate(DateTime d) => DateFormat('dd/MM/yyyy', 'pt_BR').format(d);
const _weekdays = [
  'Segunda',
  'Terça',
  'Quarta',
  'Quinta',
  'Sexta',
  'Sábado',
  'Domingo',
];

/// Rótulo relativo a [today]: hoje, ontem, dia da semana numa semana, depois dia e mês.
String relativeDate(DateTime d, DateTime today) {
  final gap = DateTime.utc(
    d.year,
    d.month,
    d.day,
  ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
  if (gap == 0) return 'Hoje';
  if (gap == -1) return 'Ontem';
  if (gap == 1) return 'Amanhã';
  if (gap.abs() < 7) return _weekdays[d.weekday - 1];
  final pattern = d.year == today.year ? "d 'de' MMMM" : "d 'de' MMMM 'de' y";
  return DateFormat(pattern, 'pt_BR').format(d);
}

String dayTitle(DateTime d) =>
    '${_weekdays[d.weekday - 1]}, ${DateFormat("d 'de' MMMM", 'pt_BR').format(d)}';

String monthName(DateTime d) =>
    toBeginningOfSentenceCase(DateFormat('MMMM yyyy', 'pt_BR').format(d));

DateTime? parseInputDate(String text) {
  if (!RegExp(r'^\d{2}/\d{2}/\d{4}$').hasMatch(text)) return null;
  final parts = text.split('/').map(int.parse).toList();
  final date = DateTime(parts[2], parts[1], parts[0]);
  if (date.year < 1900 ||
      date.year > 2200 ||
      date.day != parts[0] ||
      date.month != parts[1] ||
      date.year != parts[2]) {
    return null;
  }
  return date;
}
